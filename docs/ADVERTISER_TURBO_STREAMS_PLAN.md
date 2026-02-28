# Advertiser Dashboard - Turbo Streams Real-Time Implementation Plan

## Overview

This document outlines the complete plan for implementing real-time updates using Hotwire Turbo Streams across all Advertiser dashboard views.

## Current Advertiser Views Structure

```
app/views/advertiser/
├── analytics/
│   ├── audience.html.erb       # Audience analytics page
│   └── reports.html.erb        # Performance reports page
├── campaign_wizard/
│   ├── _wizard_content.html.erb
│   ├── _wizard_layout.html.erb
│   ├── audience.html.erb
│   ├── budget.html.erb
│   ├── details.html.erb
│   ├── platform.html.erb
│   ├── show.html.erb
│   ├── task_type.html.erb
│   ├── timing.html.erb
│   └── verification.html.erb
├── campaigns/
│   ├── index.html.erb          # Campaigns list
│   └── new.html.erb
├── dashboard/
│   ├── _account_status_card.html.erb
│   ├── _audience_reach_card.html.erb
│   ├── _budget_card.html.erb
│   ├── _campaign_overview_card.html.erb
│   ├── _conversion_rate_card.html.erb
│   ├── _pending_approvals_card.html.erb
│   ├── _performance_chart_card.html.erb
│   ├── _quick_actions_card.html.erb
│   ├── _recent_tasks_card.html.erb
│   ├── _support_card.html.erb
│   ├── _top_campaigns_card.html.erb
│   └── index.html.erb          # Main dashboard
├── finance/
│   ├── _deposit_info_section.html.erb
│   ├── _points_package_card.html.erb
│   ├── budget.html.erb         # Budget management
│   ├── deposit.html.erb        # Deposit funds
│   └── invoices.html.erb       # Invoices list
├── settings/
│   └── show.html.erb           # Settings page
├── shared/
│   ├── _sidebar.html.erb
│   ├── _stats_cards.html.erb
│   └── _topbar.html.erb
├── support/
│   └── index.html.erb          # Support tickets
└── tasks/
    └── index.html.erb          # Tasks list
```

---

## Pages Suitable for Real-Time Updates

### 🔴 HIGH PRIORITY (Real-Time Essential)

| Page | View File | Real-Time Elements | Update Frequency |
|------|-----------|-------------------|------------------|
| **Dashboard** | `dashboard/index.html.erb` | Stats cards, Budget, Pending approvals, Recent tasks, Performance chart | 30 seconds |
| **Budget** | `finance/budget.html.erb` | Available balance, Spent amount, Transactions, Platform performance | On change |
| **Tasks** | `tasks/index.html.erb` | Task completions, Status changes, Stats | On change |
| **Campaigns** | `campaigns/index.html.erb` | Campaign stats, Views, Clicks, CTR | On change |
| **Reports** | `analytics/reports.html.erb` | Live activity feed, Conversion metrics | 30 seconds |

### 🟡 MEDIUM PRIORITY (Selective Real-Time)

| Page | View File | Real-Time Elements | Update Frequency |
|------|-----------|-------------------|------------------|
| **Deposit** | `finance/deposit.html.erb` | Balance after deposit | On deposit |
| **Invoices** | `finance/invoices.html.erb` | Invoice status changes | On status change |
| **Support** | `support/index.html.erb` | Ticket updates, New messages | On change |

### 🟢 LOW PRIORITY (Static/On-Refresh)

| Page | View File | Reason |
|------|-----------|--------|
| **Settings** | `settings/show.html.erb` | User preferences - no real-time needed |
| **Campaign Wizard** | `campaign_wizard/*` | Multi-step form - no real-time needed |
| **Audience Analytics** | `analytics/audience.html.erb` | Historical data - can refresh on demand |

---

## Implementation Plan

### Phase 1: Action Cable Channel Setup

Create a single channel for all advertiser real-time updates:

```ruby
# app/channels/advertiser_dashboard_channel.rb
class AdvertiserDashboardChannel < ApplicationCable::Channel
  def subscribed
    return reject if current_user.nil? || !current_user.advertiser?
    
    stream_for current_user
    # Also stream from specific topics
    stream_from "advertiser_dashboard:#{current_user.id}"
    stream_from "advertiser_dashboard:#{current_user.id}:stats"
    stream_from "advertiser_dashboard:#{current_user.id}:budget"
    stream_from "advertiser_dashboard:#{current_user.id}:tasks"
  end

  def unsubscribed
    stop_all_streams
  end

  private

  def current_user
    # Find user from connection
    @current_user ||= User.find_by(id: connection.current_user_id)
  end
end
```

### Phase 2: Turbo Stream Partials

For each page, create turbo stream targets:

#### Dashboard Stats Cards
```erb
<!-- app/views/advertiser/dashboard/_stats_cards.html.erb -->
<div id="dashboard_stats" class="dashboard-stats-grid">
  <%= turbo_stream_from "advertiser_dashboard:#{current_user.id}:stats" %>
  <!-- Stats cards with dom_id targets -->
  <div id="stat_campaigns" class="dashboard-stat-card">...</div>
  <div id="stat_views" class="dashboard-stat-card">...</div>
  <div id="stat_completions" class="dashboard-stat-card">...</div>
  <div id="stat_spend" class="dashboard-stat-card">...</div>
</div>
```

#### Budget Card
```erb
<!-- app/views/advertiser/dashboard/_budget_card.html.erb -->
<div id="budget_card" class="card">
  <%= turbo_stream_from "advertiser_dashboard:#{current_user.id}:budget" %>
  <!-- Budget content -->
</div>
```

#### Pending Approvals
```erb
<!-- app/views/advertiser/dashboard/_pending_approvals_card.html.erb -->
<div id="pending_approvals_card" class="card">
  <%= turbo_stream_from "advertiser_dashboard:#{current_user.id}:tasks" %>
  <!-- Pending approvals content -->
</div>
```

### Phase 3: Turbo Stream Templates

Create templates for broadcasting updates:

```erb
<!-- app/views/advertiser/dashboard/_stat_campaigns.turbo_stream.erb -->
<%= turbo_stream.update "stat_campaigns" do %>
  <div class="dashboard-stat-card">
    <!-- Updated content -->
  </div>
<% end %>

<!-- app/views/advertiser/dashboard/_budget_update.turbo_stream.erb -->
<%= turbo_stream.update "budget_card" do %>
  <%= render 'budget_card', budget: @budget %>
<% end %>
```

### Phase 4: Broadcast Jobs

#### Dashboard Stats Broadcast Job
```ruby
# app/jobs/advertiser_dashboard_broadcast_job.rb
class AdvertiserDashboardBroadcastJob < ApplicationJob
  queue_as :default

  def perform(user_id, section = :all)
    user = User.find(user_id)
    return unless user&.advertiser?
    
    case section
    when :stats
      broadcast_stats(user)
    when :budget
      broadcast_budget(user)
    when :tasks
      broadcast_tasks(user)
    when :all
      broadcast_all(user)
    end
  end

  private

  def broadcast_stats(user)
    stats = calculate_stats(user)
    
    AdvertiserDashboardChannel.broadcast_to(
      user,
      turbo_stream.update("dashboard_stats") do
        ApplicationController.renderer.render(
          partial: 'advertiser/shared/stats_cards',
          locals: { stats: stats }
        )
      end
    )
  end

  def broadcast_budget(user)
    budget = calculate_budget(user)
    
    AdvertiserDashboardChannel.broadcast_to(
      user,
      turbo_stream.update("budget_card") do
        ApplicationController.renderer.render(
          partial: 'advertiser/dashboard/budget_card',
          locals: { budget: budget }
        )
      end
    )
  end

  def broadcast_tasks(user)
    tasks = recent_tasks(user)
    
    AdvertiserDashboardChannel.broadcast_to(
      user,
      turbo_stream.update("recent_tasks_card") do
        ApplicationController.renderer.render(
          partial: 'advertiser/dashboard/recent_tasks_card',
          locals: { tasks: tasks }
        )
      end
    )
  end
end
```

#### Periodic Dashboard Refresh Job
```ruby
# app/jobs/advertiser_dashboard_refresh_job.rb
class AdvertiserDashboardRefreshJob < ApplicationJob
  queue_as :default

  def perform
    User.where(role: 'advertiser').find_each do |advertiser|
      AdvertiserDashboardBroadcastJob.perform_later(advertiser.id, :stats)
    end
  end
end
```

### Phase 5: Model Callbacks for Automatic Updates

```ruby
# app/models/task_completion.rb
class TaskCompletion < ApplicationRecord
  after_create :broadcast_dashboard_update
  after_update :broadcast_dashboard_update, if: :saved_change_to_status?

  private

  def broadcast_dashboard_update
    # Notify the advertiser who owns the task
    if task&.advertiser
      AdvertiserDashboardBroadcastJob.perform_later(
        task.advertiser.id, 
        :stats
      )
      AdvertiserDashboardBroadcastJob.perform_later(
        task.advertiser.id,
        :tasks
      )
    end
  end
end

# app/models/wallet_transaction.rb
class WalletTransaction < ApplicationRecord
  after_create :broadcast_budget_update

  private

  def broadcast_budget_update
    if user&.advertiser?
      AdvertiserDashboardBroadcastJob.perform_later(user.id, :budget)
    end
  end
end
```

### Phase 6: Connection Status Indicator

Create a Stimulus controller for connection status:

```javascript
// app/javascript/controllers/dashboard_subscription_controller.js
import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

export default class extends Controller {
  static targets = ["status", "indicator"]
  static values = { userId: Number }

  connect() {
    this.subscribeToChannel()
    this.updateConnectionStatus("connecting")
  }

  disconnect() {
    if (this.subscription) {
      this.subscription.unsubscribe()
    }
  }

  subscribeToChannel() {
    const consumer = createConsumer()
    
    this.subscription = consumer.subscriptions.create(
      {
        channel: "AdvertiserDashboardChannel",
        user_id: this.userIdValue
      },
      {
        connected: () => this.updateConnectionStatus("connected"),
        disconnected: () => this.updateConnectionStatus("disconnected"),
        rejected: () => this.updateConnectionStatus("rejected"),
        received: (data) => this.handleReceived(data)
      }
    )
  }

  updateConnectionStatus(status) {
    const indicator = this.indicatorTarget
    const statusText = this.statusTarget
    
    indicator.classList.remove("connected", "disconnected", "connecting")
    
    switch(status) {
      case "connected":
        indicator.classList.add("connected")
        indicator.style.backgroundColor = "#34d399"
        statusText.textContent = "Live"
        break
      case "disconnected":
        indicator.classList.add("disconnected")
        indicator.style.backgroundColor = "#ef4444"
        statusText.textContent = "Disconnected"
        this.scheduleReconnect()
        break
      case "connecting":
        indicator.classList.add("connecting")
        indicator.style.backgroundColor = "#fbbf24"
        statusText.textContent = "Connecting..."
        break
    }
  }

  scheduleReconnect() {
    setTimeout(() => {
      this.updateConnectionStatus("connecting")
      this.subscribeToChannel()
    }, 5000)
  }

  handleReceived(data) {
    // Handle incoming turbo stream data
    if (data.html) {
      const template = document.createElement("template")
      template.innerHTML = data.html
      const content = template.content.firstChild
      const target = document.getElementById(content.getAttribute("target"))
      if (target) {
        target.innerHTML = content.innerHTML
      }
    }
  }
}
```

### Phase 7: Recurring Tasks Configuration

Update `config/recurring.yml`:

```yaml
production:
  advertiser_dashboard_refresh:
    class: AdvertiserDashboardRefreshJob
    schedule: every 30 seconds
    description: "Refresh advertiser dashboard stats"

development:
  advertiser_dashboard_refresh:
    class: AdvertiserDashboardRefreshJob
    schedule: every 1 minute
    description: "Refresh advertiser dashboard stats (dev)"
```

---

## Files to Create/Modify

### New Files to Create

| File Path | Description |
|-----------|-------------|
| `app/channels/advertiser_dashboard_channel.rb` | WebSocket channel |
| `app/jobs/advertiser_dashboard_broadcast_job.rb` | Main broadcast job |
| `app/jobs/advertiser_dashboard_refresh_job.rb` | Periodic refresh job |
| `app/javascript/controllers/dashboard_subscription_controller.js` | Stimulus controller |
| `app/views/advertiser/dashboard/_stats_update.turbo_stream.erb` | Stats turbo stream |
| `app/views/advertiser/dashboard/_budget_update.turbo_stream.erb` | Budget turbo stream |
| `app/views/advertiser/dashboard/_tasks_update.turbo_stream.erb` | Tasks turbo stream |
| `app/views/advertiser/dashboard/_connection_status.html.erb` | Connection indicator |

### Files to Modify

| File Path | Changes |
|-----------|---------|
| `app/views/layouts/advertiser_dashboard.html.erb` | Add connection status, cable_ready meta |
| `app/views/advertiser/dashboard/index.html.erb` | Add turbo_stream_from |
| `app/views/advertiser/shared/_stats_cards.html.erb` | Add DOM IDs |
| `app/views/advertiser/dashboard/_budget_card.html.erb` | Add DOM IDs |
| `app/views/advertiser/dashboard/_recent_tasks_card.html.erb` | Add DOM IDs |
| `app/views/advertiser/dashboard/_pending_approvals_card.html.erb` | Add DOM IDs |
| `app/views/advertiser/dashboard/_performance_chart_card.html.erb` | Add DOM IDs |
| `app/views/advertiser/finance/budget.html.erb` | Add turbo_stream_from |
| `app/views/advertiser/tasks/index.html.erb` | Add turbo_stream_from |
| `app/views/advertiser/campaigns/index.html.erb` | Add turbo_stream_from |
| `app/views/advertiser/analytics/reports.html.erb` | Add turbo_stream_from for live activity |
| `config/cable.yml` | Configure development adapter |
| `config/recurring.yml` | Add periodic jobs |
| `app/models/task_completion.rb` | Add broadcast callbacks |
| `app/models/wallet_transaction.rb` | Add broadcast callbacks |

---

## Implementation Order

1. **Phase 1**: Create Action Cable Channel (30 min)
2. **Phase 2**: Add DOM IDs to all dashboard partials (45 min)
3. **Phase 3**: Create broadcast jobs (1 hour)
4. **Phase 4**: Add turbo_stream_from to views (30 min)
5. **Phase 5**: Create Stimulus controller for connection status (30 min)
6. **Phase 6**: Add model callbacks (30 min)
7. **Phase 7**: Configure recurring tasks (15 min)
8. **Phase 8**: Testing and debugging (1 hour)

**Total Estimated Time**: 4-5 hours

---

## Real-Time Data Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                     USER ACTION TRIGGERS                        │
│  (Task Completion / Deposit / Campaign Status Change)           │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    MODEL CALLBACK                               │
│  after_create :broadcast_dashboard_update                       │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│              BROADCAST JOB (Background)                         │
│  AdvertiserDashboardBroadcastJob.perform_later(user_id, :stats) │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                  ACTION CABLE SERVER                            │
│  AdvertiserDashboardChannel.broadcast_to(user, turbo_stream)    │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                  WEBSOCKET CONNECTION                           │
│  Single persistent connection per advertiser                     │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    BROWSER CLIENT                               │
│  Turbo Stream updates DOM elements by ID                         │
│  No page refresh needed                                          │
└─────────────────────────────────────────────────────────────────┘
```

---

## Benefits

1. **Single WebSocket Connection**: All dashboard updates use one connection
2. **Efficient Updates**: Only changed data is broadcast
3. **Automatic Reconnection**: Built into Turbo/Action Cable
4. **Scalable**: Uses Solid Cable (database-backed) in production
5. **Graceful Degradation**: Falls back to polling if WebSocket fails
6. **User Experience**: Real-time updates without page refresh

---

## Testing Checklist

- [ ] Dashboard stats update in real-time
- [ ] Budget card updates after deposit
- [ ] Task completions appear immediately
- [ ] Pending approvals count updates
- [ ] Performance chart refreshes
- [ ] Connection status indicator works
- [ ] Reconnection works after disconnect
- [ ] Multiple tabs stay in sync
- [ ] No memory leaks in long sessions
- [ ] Works on mobile browsers

---

## Notes

- Development uses async adapter by default; for testing websockets locally, consider using Redis
- Production uses Solid Cable which stores messages in the database
- The connection indicator shows users when they're receiving live updates
- Model callbacks ensure automatic updates when data changes
- The recurring job provides periodic refresh for all advertisers

---

Created: February 23, 2026
Author: Cline AI Assistant