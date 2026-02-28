# Advertiser Module - Complete Dynamic Implementation Plan

## 📊 Deep Analysis Report

### Analysis Date: 2026-02-24
### Total Files Analyzed: 62 files (52 views + 10 controllers)

---

## 🎯 Controller Analysis Summary

### ✅ DYNAMIC Controllers (4/10) - Already Working
| Controller | Status | Models Used |
|------------|--------|-------------|
| `notifications_controller.rb` | ✅ DYNAMIC | Notification |
| `settings_controller.rb` | ✅ DYNAMIC | User, UserPreference |
| `campaign_wizard_controller.rb` | ✅ DYNAMIC | Task, Wallet, Platform, TaskAction, WalletTransaction |
| `campaign_drafts_controller.rb` | ✅ DYNAMIC | CampaignDraft |

### ❌ DUMMY Controllers (6/10) - Need Implementation
| Controller | Status | Dummy Methods |
|------------|--------|---------------|
| `dashboard_controller.rb` | ❌ ALL DUMMY | 12 cards, all placeholder |
| `finance_controller.rb` | ❌ ALL DUMMY | budget, deposit, invoices |
| `analytics_controller.rb` | ❌ ALL DUMMY | reports, audience |
| `tasks_controller.rb` | ❌ ALL DUMMY | tasks_list, tasks_stats |
| `support_controller.rb` | ❌ ALL DUMMY | support_tickets, faqs |
| `campaigns_controller.rb` | ❌ ALL DUMMY | campaigns_list, campaigns_stats |

---

## 📋 Page-by-Page Analysis

### 1. DASHBOARD PAGE (`/advertiser/dashboard`)

#### Cards with Dummy Data:
1. **Stats Cards** - campaigns: 3, views: 45000, completions: 1234, spend: 5000
2. **Campaign Overview Card** - active: 3, paused: 1, completed: 5, budget_used: 35%
3. **Performance Chart Card** - views: 12500, clicks: 2340, ctr: 18.7
4. **Budget Card** - available: 25000, spent: 5000
5. **Audience Reach Card** - total_reach: 125000, active_users: 45000
6. **Conversion Rate Card** - rate: 12.5, trend: 2.3
7. **Pending Approvals Card** - count: 5, submissions: 23
8. **Recent Tasks Card** - 5 hardcoded tasks
9. **Top Campaigns Card** - 4 hardcoded campaigns
10. **Account Status Card** - level: 'Verified', trust_score: 95
11. **Support Card** - open_tickets: 2, response_time: '2 hours'
12. **Quick Actions Card** - Static (no data needed)

---

### 2. FINANCE PAGE (`/advertiser/finance`)

#### Budget Page:
- `total_budget: 100000` - DUMMY
- `available: 25000` - DUMMY
- `spent_this_month: 15000` - DUMMY
- `pending: 5000` - DUMMY
- `reserved: 55000` - DUMMY
- 4 hardcoded transactions - DUMMY

#### Deposit Page:
- 7 hardcoded packages - DUMMY
- 3 payment methods - DUMMY

#### Invoices Page:
- 4 hardcoded invoices - DUMMY

---

### 3. ANALYTICS PAGE (`/advertiser/analytics`)

#### Reports Page:
- `total_views: 125000` - DUMMY
- `total_clicks: 8500` - DUMMY
- `total_conversions: 1420` - DUMMY
- `avg_ctr: 6.8` - DUMMY
- `avg_cpc: 5.88` - DUMMY
- `total_spend: 50000` - DUMMY
- 7 days hardcoded daily_performance - DUMMY

#### Audience Page:
- 4 age groups - DUMMY
- 4 locations - DUMMY
- 3 device types - DUMMY

---

### 4. TASKS PAGE (`/advertiser/tasks`)

- 6 hardcoded tasks - DUMMY
- `total: 6, active: 4, paused: 1, completed: 1` - DUMMY
- `total_completions: 1056, total_spent: 12266` - DUMMY

---

### 5. SUPPORT PAGE (`/advertiser/support`)

- 3 hardcoded support tickets - DUMMY
- 3 hardcoded FAQs - DUMMY

---

### 6. CAMPAIGNS PAGE (`/advertiser/campaigns`)

- 5 hardcoded campaigns - DUMMY
- `total: 5, active: 3, paused: 1, completed: 1` - DUMMY

---

## 🗃️ New Models Required

### 1. `CampaignImpression`
```ruby
create_table :campaign_impressions do |t|
  t.references :advertiser, foreign_key: { to_table: :users }
  t.references :task, foreign_key: true
  t.integer :count, default: 0
  t.date :recorded_date
  t.timestamps
end
```

### 2. `CampaignClick`
```ruby
create_table :campaign_clicks do |t|
  t.references :advertiser, foreign_key: { to_table: :users }
  t.references :task, foreign_key: true
  t.references :earner, foreign_key: { to_table: :users }
  t.string :click_type
  t.timestamps
end
```

### 3. `CampaignSpend`
```ruby
create_table :campaign_spends do |t|
  t.references :advertiser, foreign_key: { to_table: :users }
  t.references :task, foreign_key: true
  t.decimal :amount, precision: 10, scale: 2
  t.string :spend_type
  t.timestamps
end
```

### 4. `AudienceMetric`
```ruby
create_table :audience_metrics do |t|
  t.references :advertiser, foreign_key: { to_table: :users }
  t.integer :unique_users, default: 0
  t.integer :active_users, default: 0
  t.string :age_group
  t.string :country
  t.string :device_type
  t.date :recorded_date
  t.timestamps
end
```

### 5. `SupportTicket`
```ruby
create_table :support_tickets do |t|
  t.references :user, foreign_key: true
  t.string :subject
  t.text :message
  t.integer :status, default: 0
  t.integer :priority, default: 0
  t.datetime :responded_at
  t.timestamps
end
```

### 6. `Invoice`
```ruby
create_table :invoices do |t|
  t.string :invoice_number
  t.references :advertiser, foreign_key: { to_table: :users }
  t.decimal :amount, precision: 10, scale: 2
  t.integer :status, default: 0
  t.string :campaign_name
  t.date :invoice_date
  t.timestamps
end
```

### 7. `AdvertiserProfile`
```ruby
create_table :advertiser_profiles do |t|
  t.references :user, foreign_key: true
  t.integer :trust_score, default: 0
  t.string :company_name
  t.string :website
  t.text :description
  t.timestamps
end
```

### 8. `Faq` (Optional - can be static)
```ruby
create_table :faqs do |t|
  t.string :question
  t.text :answer
  t.string :category
  t.integer :sort_order
  t.timestamps
end
```

---

## 📦 Existing Models to Update

### Task Model - Add Fields:
- `campaign_name` - string
- `views_count` - integer, default: 0
- `clicks_count` - integer, default: 0
- `conversions_count` - integer, default: 0

### Wallet Model - Add Methods:
- `total_deposits` - sum of all credits
- `total_spent` - sum of all debits
- `monthly_spend` - current month debits

---

## 📦 Required Gems

### Already Installed:
- devise, pundit, sidekiq, turbo-rails, wicked

### Recommended Additions:
```ruby
# Gemfile
gem 'ahoy_matey'       # Analytics tracking
gem 'groupdate'        # Time-based grouping
gem 'counter_culture'  # Counter caches
```

---

## 📋 Implementation Phases

### Phase 1: Dashboard Controller (Priority: HIGH)
**Files to Modify:**
- `app/controllers/advertiser/dashboard_controller.rb`

**Tasks:**
- [ ] Replace `active_campaigns_count` with real Task query
- [ ] Replace `total_views` with CampaignImpression query
- [ ] Replace `total_completions` with TaskCompletion query
- [ ] Replace `total_spend` with CampaignSpend query
- [ ] Replace `recent_tasks` with real Task query
- [ ] Replace `top_campaigns` with real Task query
- [ ] Replace `pending_approvals_count` with TaskCompletion query
- [ ] Add caching for expensive queries

---

### Phase 2: Finance Controller (Priority: HIGH)
**Files to Modify:**
- `app/controllers/advertiser/finance_controller.rb`

**Tasks:**
- [ ] Create Invoice model
- [ ] Replace `budget` with Wallet queries
- [ ] Replace `transactions` with WalletTransaction query
- [ ] Replace `invoices` with Invoice query
- [ ] Implement deposit flow with payment gateway

---

### Phase 3: Tasks Controller (Priority: MEDIUM)
**Files to Modify:**
- `app/controllers/advertiser/tasks_controller.rb`

**Tasks:**
- [ ] Replace `tasks_list` with Task.where(advertiser: current_user)
- [ ] Replace `tasks_stats` with real counts
- [ ] Implement show action with real Task

---

### Phase 4: Campaigns Controller (Priority: MEDIUM)
**Files to Modify:**
- `app/controllers/advertiser/campaigns_controller.rb`

**Tasks:**
- [ ] Replace `campaigns_list` with Task query (campaigns are Tasks)
- [ ] Replace `campaigns_stats` with real counts
- [ ] Implement create/update/pause/activate actions

---

### Phase 5: Analytics Controller (Priority: MEDIUM)
**Files to Modify:**
- `app/controllers/advertiser/analytics_controller.rb`

**Tasks:**
- [ ] Create CampaignImpression model
- [ ] Create CampaignClick model
- [ ] Create AudienceMetric model
- [ ] Replace all dummy data with real queries
- [ ] Add date range filtering

---

### Phase 6: Support Controller (Priority: LOW)
**Files to Modify:**
- `app/controllers/advertiser/support_controller.rb`

**Tasks:**
- [ ] Create SupportTicket model
- [ ] Replace `support_tickets` with real query
- [ ] Implement create/show actions
- [ ] Add Faq model (optional)

---

## ⚡ Quick Wins (Can Implement Immediately)

### Using Existing Models:

1. **Dashboard - Recent Tasks**
```ruby
def recent_tasks
  Task.where(advertiser: current_user).order(created_at: :desc).limit(5)
end
```

2. **Dashboard - Campaign Overview**
```ruby
def campaign_stats
  {
    active: Task.where(advertiser: current_user, status: 'active').count,
    paused: Task.where(advertiser: current_user, status: 'paused').count,
    completed: Task.where(advertiser: current_user, status: 'completed').count
  }
end
```

3. **Dashboard - Pending Approvals**
```ruby
def pending_approvals_count
  TaskCompletion.joins(:task)
    .where(tasks: { advertiser: current_user }, status: 'pending')
    .count
end
```

4. **Finance - Budget**
```ruby
def budget
  wallet = current_user.wallet
  {
    available: wallet&.balance || 0,
    spent_this_month: wallet&.transactions
      .where(transaction_type: 'debit', created_at: Time.current.beginning_of_month..)
      .sum(:amount) || 0
  }
end
```

5. **Tasks - Index**
```ruby
def index
  @tasks = Task.where(advertiser: current_user).order(created_at: :desc)
  @stats = {
    total: @tasks.count,
    active: @tasks.where(status: 'active').count,
    paused: @tasks.where(status: 'paused').count,
    completed: @tasks.where(status: 'completed').count
  }
end
```

---

## 📊 Implementation Priority Matrix

| Page | Impact | Effort | Priority |
|------|--------|--------|----------|
| Dashboard | HIGH | MEDIUM | P1 |
| Finance | HIGH | MEDIUM | P1 |
| Tasks | HIGH | LOW | P2 |
| Campaigns | MEDIUM | LOW | P2 |
| Analytics | MEDIUM | HIGH | P3 |
| Support | LOW | MEDIUM | P4 |

---

## 📁 Files to Create

### Models:
- `app/models/campaign_impression.rb`
- `app/models/campaign_click.rb`
- `app/models/campaign_spend.rb`
- `app/models/audience_metric.rb`
- `app/models/support_ticket.rb`
- `app/models/invoice.rb`
- `app/models/advertiser_profile.rb`

### Migrations:
- `db/migrate/xxxx_create_campaign_impressions.rb`
- `db/migrate/xxxx_create_campaign_clicks.rb`
- `db/migrate/xxxx_create_campaign_spends.rb`
- `db/migrate/xxxx_create_audience_metrics.rb`
- `db/migrate/xxxx_create_support_tickets.rb`
- `db/migrate/xxxx_create_invoices.rb`
- `db/migrate/xxxx_create_advertiser_profiles.rb`

### Services:
- `app/services/dashboard_analytics_service.rb`
- `app/services/campaign_metrics_service.rb`

### Jobs:
- `app/jobs/metrics_aggregation_job.rb`
- `app/jobs/audience_analysis_job.rb`

---

## Summary

| Metric | Count |
|--------|-------|
| Total Controllers | 10 |
| Dynamic Controllers | 4 (40%) |
| Dummy Controllers | 6 (60%) |
| Total View Files | 52 |
| New Models Needed | 7-8 |
| Quick Wins Available | 5 |

**Status: 60% of advertiser module needs dynamic implementation**

---

**Plan Created: 2026-02-24**
**Ready for Implementation**