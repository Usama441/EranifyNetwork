# Notification System Implementation Plan

## Overview

This document outlines the complete notification system implementation for both Advertiser and Earner dashboards in the EarnyfyNetwork application.

---

## Current State Analysis

### Existing Infrastructure
- **Notification Model**: Already exists at `app/models/notification.rb` with earner-focused types
- **Both Topbars**: Have static notification dropdowns (placeholder UI)
- **Settings Pages**: Both roles have notification preference toggles

### Database Schema
```ruby
create_table :notifications do |t|
  t.references :user, null: false, foreign_key: true
  t.string :title, null: false
  t.text :message
  t.string :notification_type, null: false, default: 'system'
  t.boolean :read, default: false
  t.json :data
  t.string :link
  t.timestamps
end
```

---

## Notification Types

### Earner Notification Types

| Category | Type | Trigger | Priority | Icon |
|----------|------|---------|----------|------|
| **Task** | `task_approved` | Admin approves completed task | High | ✅ |
| | `task_rejected` | Admin rejects task submission | High | ❌ |
| | `new_tasks` | New matching tasks available | Medium | 📋 |
| **Earnings** | `earning_received` | Points credited to wallet | Medium | 💰 |
| | `bonus_earned` | Streak bonus, referral bonus | Medium | 🎁 |
| **Withdrawal** | `withdrawal_pending` | Withdrawal request submitted | Medium | ⏳ |
| | `withdrawal_processed` | Money sent to payment method | High | 💸 |
| | `withdrawal_failed` | Withdrawal failed | High | ⚠️ |
| **KYC** | `kyc_approved` | KYC verification approved | High | ✅ |
| | `kyc_rejected` | KYC verification rejected | High | ❌ |
| **Referral** | `referral_joined` | Someone used referral code | Medium | 👥 |
| | `referral_bonus` | Referral bonus credited | Medium | 🎁 |
| **Streak** | `streak_milestone` | Streak achievement (7, 30 days) | Low | 🔥 |
| | `streak_at_risk` | Streak will expire soon | Medium | ⚠️ |
| **Security** | `security_alert` | Login from new device | High | 🔒 |

### Advertiser Notification Types

| Category | Type | Trigger | Priority | Icon |
|----------|------|---------|----------|------|
| **Campaign** | `campaign_approved` | Campaign approved by admin | High | ✅ |
| | `campaign_rejected` | Campaign rejected | High | ❌ |
| | `campaign_paused` | Auto-paused (budget exhausted) | High | ⏸️ |
| | `campaign_completed` | Campaign ended | Medium | 🏁 |
| **Budget** | `low_balance` | Balance below threshold | High | ⚠️ |
| | `deposit_success` | Deposit confirmed | Medium | 💰 |
| | `deposit_failed` | Deposit failed | High | ❌ |
| **Tasks** | `task_completed` | User completed task | Medium | ✅ |
| | `task_milestone` | Task reaches 25%, 50%, 100% | Low | 🎯 |
| **Performance** | `weekly_report` | Weekly summary ready | Low | 📊 |
| **Support** | `support_reply` | Support ticket response | Medium | 💬 |

---

## File Structure

```
app/
├── models/
│   ├── notification.rb (update with all types)
│   └── concerns/
│       └── notifiable.rb (new - shared notification logic)
├── services/
│   ├── base_notification_service.rb (new - base class)
│   ├── advertiser_notification_service.rb (new)
│   └── earner_notification_service.rb (new)
├── channels/
│   └── notifications_channel.rb (new - real-time)
├── controllers/
│   ├── advertiser/
│   │   └── notifications_controller.rb (new)
│   └── earner/
│       └── notifications_controller.rb (new)
├── jobs/
│   ├── notification_broadcast_job.rb (new)
│   ├── low_balance_check_job.rb (new)
│   └── weekly_report_job.rb (new)
├── views/
│   ├── shared/
│   │   ├── _notifications_dropdown.html.erb (new)
│   │   └── _notification_item.html.erb (new)
│   ├── advertiser/
│   │   └── notifications/
│   │       └── index.html.erb (new)
│   └── earner/
│       └── notifications/
│           └── index.html.erb (new)
└── javascript/
    └── controllers/
        └── notifications_controller.js (new)
```

---

## Implementation Details

### Phase 1: Backend - Models & Services

#### 1.1 Updated Notification Model
```ruby
# app/models/notification.rb
class Notification < ApplicationRecord
  belongs_to :user

  # Combined enums for both roles
  enum :notification_type, {
    # Earner types
    earning: 'earning',
    withdrawal: 'withdrawal',
    referral: 'referral',
    kyc: 'kyc',
    task: 'task',
    bonus: 'bonus',
    security: 'security',
    streak: 'streak',
    # Advertiser types
    campaign: 'campaign',
    budget: 'budget',
    deposit: 'deposit',
    performance: 'performance',
    support: 'support'
  }

  enum :priority, { low: 0, medium: 1, high: 2 }

  scope :unread, -> { where(read: false) }
  scope :recent, -> { order(created_at: :desc) }
  
  # ... helper methods
end
```

#### 1.2 Notifiable Concern
```ruby
# app/models/concerns/notifiable.rb
module Notifiable
  extend ActiveSupport::Concern

  included do
    has_many :notifications, as: :notifiable
  end

  def notify_users(users, title:, message:, type:, **options)
    # ...
  end
end
```

#### 1.3 Notification Services
- `BaseNotificationService` - Base class with common functionality
- `AdvertiserNotificationService` - Advertiser-specific notifications
- `EarnerNotificationService` - Earner-specific notifications

### Phase 2: Controllers

#### 2.1 NotificationsController (Advertiser & Earner)
```ruby
# Actions:
# - index: List all notifications (paginated)
# - show: Get single notification details
# - mark_as_read: Mark single notification as read
# - mark_all_read: Mark all as read
# - destroy: Delete notification
# - clear_all: Delete all read notifications
```

#### 2.2 Routes
```ruby
# config/routes.rb
namespace :advertiser do
  resources :notifications, only: [:index] do
    collection do
      post :mark_all_read
      delete :clear_all
    end
    member do
      post :mark_as_read
    end
  end
end

namespace :earner do
  resources :notifications, only: [:index] do
    collection do
      post :mark_all_read
      delete :clear_all
    end
    member do
      post :mark_as_read
    end
  end
end
```

### Phase 3: Frontend

#### 3.1 Shared Partial: `_notification_item.html.erb`
- Reusable notification item component
- Icons, colors based on notification type
- Time ago display
- Read/unread styling

#### 3.2 Topbar Dropdown Update
- Replace hardcoded content with dynamic notifications
- Show unread count badge
- Real-time updates via Turbo Streams

#### 3.3 Notifications Index Page
- Full list of notifications
- Filter by type and read status
- Bulk actions

### Phase 4: Real-time Updates

#### 4.1 NotificationsChannel
```ruby
# app/channels/notifications_channel.rb
class NotificationsChannel < ApplicationCable::Channel
  def subscribed
    stream_for current_user
  end
end
```

#### 4.2 JavaScript Controller
```javascript
// app/javascript/controllers/notifications_controller.js
// - Subscribe to notifications channel
// - Update badge count
// - Show toast notifications
// - Play sound (optional)
```

### Phase 5: Background Jobs

#### 5.1 NotificationBroadcastJob
- Broadcast new notifications via ActionCable
- Update badge counts in real-time

#### 5.2 LowBalanceCheckJob
- Check advertiser balances
- Create low balance notifications
- Run hourly

#### 5.3 WeeklyReportJob
- Generate weekly performance reports
- Create notification for advertisers
- Run weekly on Monday

---

## Integration Points

### Triggers for Earner Notifications

| Event | Location | Notification Created |
|-------|----------|---------------------|
| Task completion approved | `TaskCompletion#approve!` | `task_approved` |
| Task completion rejected | `TaskCompletion#reject!` | `task_rejected` |
| New tasks available | `NewTasksJob` | `new_tasks` |
| Points credited | `Wallet#credit!` | `earning_received` |
| Bonus credited | `StreakCalculationJob` | `bonus_earned` |
| Withdrawal created | `Withdrawal#create` | `withdrawal_pending` |
| Withdrawal processed | `Withdrawal#process!` | `withdrawal_processed` |
| KYC approved | `Kyc#approve!` | `kyc_approved` |
| Referral joined | `Referral#create` | `referral_joined` |

### Triggers for Advertiser Notifications

| Event | Location | Notification Created |
|-------|----------|---------------------|
| Campaign approved | `Campaign#approve!` | `campaign_approved` |
| Campaign rejected | `Campaign#reject!` | `campaign_rejected` |
| Budget exhausted | `LowBalanceCheckJob` | `low_balance` |
| Deposit success | `Deposit#confirm!` | `deposit_success` |
| Task completed | `TaskCompletion#create` | `task_completed` |
| Weekly report | `WeeklyReportJob` | `weekly_report` |

---

## User Preferences Integration

The notification system respects user preferences from the settings page:

### Advertiser Preferences
- `campaign_alerts` - Campaign status notifications
- `budget_alerts` - Low balance, deposit notifications
- `task_completions` - Task completion notifications
- `weekly_reports` - Weekly summary notifications
- `marketing_emails` - Promotional notifications

### Earner Preferences
- `email_notifications` - Email delivery
- `push_notifications` - Browser push
- `task_reminders` - Task-related notifications
- `withdrawal_notifications` - Withdrawal updates
- `referral_notifications` - Referral updates

---

## API Response Format

```json
{
  "id": 1,
  "title": "Task Approved!",
  "message": "Your task 'Follow Instagram Page' has been approved.",
  "notification_type": "task",
  "priority": "high",
  "read": false,
  "link": "/earner/my_tasks",
  "icon": "check-circle",
  "color": "#34d399",
  "created_at": "2026-02-24T12:00:00Z",
  "time_ago": "5 minutes ago"
}
```

---

## Testing Checklist

- [ ] Notification model validations
- [ ] Notification service methods
- [ ] Controller actions (CRUD)
- [ ] Real-time broadcasts
- [ ] User preference respect
- [ ] Badge count updates
- [ ] Mark as read functionality
- [ ] Bulk actions
- [ ] Background jobs

---

## Deployment Notes

1. Run database migrations (already done for notifications table)
2. Restart Sidekiq/Background workers
3. Clear Rails cache
4. Test ActionCable connections

---

## Future Enhancements

1. **Email Notifications** - Send email for high-priority notifications
2. **Push Notifications** - Web push API integration
3. **Notification Digests** - Daily/weekly digest emails
4. **Sound Alerts** - Customizable notification sounds
5. **Notification Categories** - User can customize per-category settings