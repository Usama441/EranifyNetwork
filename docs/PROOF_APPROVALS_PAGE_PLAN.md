# Proof Approvals Page - Implementation Plan

## Overview
Tasks page ko replace karke **"Proof Approvals"** page banana hai jahan advertiser unke tasks ke liye submitted proofs ko review aur approve/reject kar saken.

## Current Date
Created: February 25, 2026

---

## Task Completion Flow Logic

```
┌─────────────────────────────────────────────────────────────┐
│                    TASK COMPLETION FLOW                      │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  User completes task →                                       │
│         │                                                    │
│         ▼                                                    │
│  ┌─────────────────┐                                         │
│  │ proof_required? │                                         │
│  └────────┬────────┘                                         │
│           │                                                  │
│     ┌─────┴─────┐                                            │
│     │           │                                            │
│    YES          NO                                           │
│     │           │                                            │
│     ▼           ▼                                            │
│ ┌─────────┐  ┌──────────────────────┐                        │
│ │ PENDING │  │ AUTO-APPROVE         │                        │
│ │ (wait)  │  │ Points credited now  │                        │
│ └────┬────┘  └──────────────────────┘                        │
│      │                                                       │
│      ▼                                                       │
│  Advertiser reviews                                          │
│  on Proof Approvals page                                     │
│      │                                                       │
│  ┌───┴───┐                                                   │
│  │       │                                                   │
│ Approve  Reject                                              │
│  │       │                                                   │
│  ▼       ▼                                                   │
│ Points  No points                                            │
│credited                                                       │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

---

## Key Points

### Proof Required Tasks (`task.proof_required = true`)
- Task completion status: `pending`
- Advertiser ko Proof Approvals page par dikhna chahiye
- Advertiser manually approve/reject karega
- Points approval ke baad credit honge

### Non-Proof Tasks (`task.proof_required = false`)
- Task completion status: `approved` (auto)
- Points immediately credit ho jayenge
- Proof Approvals page par NAHI dikhna chahiye

---

## Existing Database Schema

### Tasks Table
```ruby
# Already exists
t.boolean "proof_required", default: false
t.string "proof_type"
t.boolean "manual_approval", default: false
```

### Task Completions Table
```ruby
# Already exists
t.string "proof_url"
t.text "submission_data"
t.string "status", default: "pending"
t.integer "points_awarded"
t.decimal "amount_awarded", precision: 10, scale: 2
t.datetime "reviewed_at"
t.bigint "reviewer_id"
t.text "rejection_reason"
```

---

## Implementation Checklist

### 1. Model Changes (TaskCompletion)
- [ ] Add auto-approve logic for tasks without proof requirement
- [ ] Add callback: `after_create :auto_approve_if_no_proof_required`
- [ ] Scope: `pending_proof_review` - only proof_required pending tasks

### 2. Controller Changes (Advertiser::TasksController)
- [ ] New action: `proof_approvals` - list pending proof submissions
- [ ] New action: `approve_proof` - approve a submission
- [ ] New action: `reject_proof` - reject a submission
- [ ] Update `proof_approvals` to filter only `proof_required: true` tasks

### 3. Routes
```ruby
# Add to routes.rb
namespace :advertiser do
  resources :tasks do
    collection do
      get :proof_approvals
    end
    member do
      post :approve_proof
      post :reject_proof
    end
  end
end
```

### 4. Views
- [ ] Create `app/views/advertiser/tasks/proof_approvals.html.erb`
- [ ] Proof cards with image preview
- [ ] Approve/Reject buttons
- [ ] Stats (pending count, approved today)
- [ ] Filters (by task, status, date)

### 5. Sidebar Update
- [ ] Change "Tasks" to "Proof Approvals"
- [ ] Add pending count badge

### 6. Styling
- [ ] CSS for proof cards
- [ ] Status badges
- [ ] Modal for full proof view

---

## UI Design

### Page Layout
```
┌─────────────────────────────────────────────────────────────┐
│  Proof Approvals                    [Pending: 12]           │
├─────────────────────────────────────────────────────────────┤
│  Filters: [All Tasks ▼] [All Status ▼] [Date Range]        │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────────────────────────────────────────────────┐   │
│  │ [Proof Image Preview]                               │   │
│  │ User: @username                                     │   │
│  │ Task: Follow on Instagram                           │   │
│  │ Submitted: 2 hours ago                              │   │
│  │ Reward: Rs. 5                                       │   │
│  │                                                     │   │
│  │ [View Full Proof] [✓ Approve] [✗ Reject]           │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                             │
│  ... more submissions ...                                   │
└─────────────────────────────────────────────────────────────┘
```

### Proof Card Structure
```
┌────────────────────────────────────────────┐
│  ┌──────────┐  Task: Follow on Instagram   │
│  │ Preview  │  Platform: Instagram         │
│  │  Image   │  User: @username             │
│  │          │  Submitted: 2 hours ago      │
│  └──────────┘  Reward: Rs. 5               │
│                                              │
│  ┌────────────────────────────────────────┐ │
│  │ Proof URL/Text submitted by user       │ │
│  └────────────────────────────────────────┘ │
│                                              │
│  [View Full] [✓ Approve] [✗ Reject]         │
└────────────────────────────────────────────┘
```

---

## Stats Cards

1. **Pending Approvals** - Yellow/Orange
2. **Approved Today** - Green
3. **Rejected Today** - Red
4. **Total Processed** - Blue

---

## Files to Create/Modify

### New Files
1. `app/views/advertiser/tasks/proof_approvals.html.erb`
2. `app/views/advertiser/tasks/_proof_card.html.erb`
3. `app/assets/stylesheets/proof_approvals.css`

### Modified Files
1. `app/controllers/advertiser/tasks_controller.rb`
2. `app/models/task_completion.rb`
3. `config/routes.rb`
4. `app/views/advertiser/shared/_sidebar.html.erb`

---

## API Endpoints

### GET /advertiser/tasks/proof_approvals
List all pending proof submissions for tasks with `proof_required: true`

### POST /advertiser/tasks/:id/approve_proof
Approve a proof submission
- Credits points to user
- Updates task completion status to `approved`
- Records reviewer and timestamp

### POST /advertiser/tasks/:id/reject_proof
Reject a proof submission
- Updates task completion status to `rejected`
- Records rejection reason
- No points credited

---

## Notes

- Implementation pending until user confirms
- This plan document serves as reference for future implementation
- All required database fields already exist
- TaskCompletion model already has `approve!` and `reject!` methods

---

## Status
📋 **PLANNED** - Awaiting implementation





