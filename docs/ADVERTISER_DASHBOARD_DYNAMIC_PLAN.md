# Advertiser Dashboard Dynamic Implementation Plan

## 📊 Deep Analysis Report

### Current Status
**All data is DUMMY/PLACEHOLDER** - Dashboard controller returns hardcoded values for all metrics.

---

## 🎯 Dashboard Cards Analysis (12 Cards)

### 1. **Stats Cards** (`_stats_cards.html.erb`)
**Current Dummy Data:**
- `campaigns: 3`
- `views: 45000`
- `completions: 1234`
- `spend: 5000`

**Required Models:**
- `Task` (existing) - for campaign count
- `TaskCompletion` (existing) - for completions
- `CampaignImpression` (NEW) - for views
- `CampaignSpend` (NEW) - for spend tracking

**Dynamic Implementation:**
```ruby
def active_campaigns_count
  Task.where(advertiser: current_user, status: 'active').count
end

def total_views
  CampaignImpression.where(advertiser: current_user).sum(:count)
end

def total_completions
  TaskCompletion.joins(:task).where(tasks: { advertiser: current_user }).count
end

def total_spend
  CampaignSpend.where(advertiser: current_user).sum(:amount)
end
```

---

### 2. **Campaign Overview Card** (`_campaign_overview_card.html.erb`)
**Current Dummy Data:**
- `active: 3`
- `paused: 1`
- `completed: 5`
- `budget_used: 35`

**Required Models:**
- `Task` (existing) - with status enum

**Dynamic Implementation:**
```ruby
def active_campaigns_count
  Task.where(advertiser: current_user, status: 'active').count
end

def paused_campaigns_count
  Task.where(advertiser: current_user, status: 'paused').count
end

def completed_campaigns_count
  Task.where(advertiser: current_user, status: 'completed').count
end

def budget_percentage_used
  return 0 if monthly_budget.zero?
  ((monthly_spend.to_f / monthly_budget) * 100).round(1)
end
```

---

### 3. **Performance Chart Card** (`_performance_chart_card.html.erb`)
**Current Dummy Data:**
- `views: 12500`
- `clicks: 2340`
- `ctr: 18.7`

**Required Models:**
- `CampaignImpression` (NEW) - daily views
- `CampaignClick` (NEW) - daily clicks
- `PerformanceMetric` (NEW) - aggregated metrics

**Dynamic Implementation:**
```ruby
def weekly_views
  CampaignImpression.where(advertiser: current_user, created_at: 7.days.ago..Time.current).sum(:count)
end

def weekly_clicks
  CampaignClick.where(advertiser: current_user, created_at: 7.days.ago..Time.current).sum(:count)
end

def click_through_rate
  return 0 if weekly_views.zero?
  ((weekly_clicks.to_f / weekly_views) * 100).round(2)
end
```

---

### 4. **Budget Card** (`_budget_card.html.erb`)
**Current Dummy Data:**
- `available: 25000`
- `spent: 5000`

**Required Models:**
- `Wallet` (existing) - advertiser balance
- `CampaignSpend` (NEW) - spending history

**Dynamic Implementation:**
```ruby
def available_budget
  current_user.wallet&.balance || 0
end

def monthly_spend
  CampaignSpend.where(advertiser: current_user, created_at: Time.current.beginning_of_month..Time.current).sum(:amount)
end
```

---

### 5. **Quick Actions Card** (`_quick_actions_card.html.erb`)
**Status: STATIC** - No data needed, just navigation links

---

### 6. **Audience Reach Card** (`_audience_reach_card.html.erb`)
**Current Dummy Data:**
- `total_reach: 125000`
- `active_users: 45000`
- `age_group: '18-34'`
- `top_location: 'Pakistan'`

**Required Models:**
- `AudienceMetric` (NEW) - aggregated audience data
- `UserDemographic` (NEW) - age, location data

**Dynamic Implementation:**
```ruby
def total_audience_reach
  AudienceMetric.where(advertiser: current_user).sum(:unique_users)
end

def active_audience_users
  AudienceMetric.where(advertiser: current_user, active: true).sum(:active_users)
end

def primary_age_group
  UserDemographic.joins(task_completions: :task)
    .where(tasks: { advertiser: current_user })
    .group('age_group')
    .order('count DESC')
    .first&.age_group || 'N/A'
end

def top_location
  UserDemographic.joins(task_completions: :task)
    .where(tasks: { advertiser: current_user })
    .group('country')
    .order('count DESC')
    .first&.country || 'N/A'
end
```

---

### 7. **Conversion Rate Card** (`_conversion_rate_card.html.erb`)
**Current Dummy Data:**
- `rate: 12.5`
- `trend: 2.3`

**Required Models:**
- `ConversionMetric` (NEW) - daily conversion tracking

**Dynamic Implementation:**
```ruby
def average_conversion_rate
  total_completions = TaskCompletion.joins(:task).where(tasks: { advertiser: current_user }).count
  total_views = CampaignImpression.where(advertiser: current_user).sum(:count)
  return 0 if total_views.zero?
  ((total_completions.to_f / total_views) * 100).round(2)
end

def conversion_trend
  current_rate = average_conversion_rate
  previous_rate = ConversionMetric.where(advertiser: current_user, period: 'last_month').first&.rate || 0
  return 0 if previous_rate.zero?
  (((current_rate - previous_rate).to_f / previous_rate) * 100).round(2)
end
```

---

### 8. **Recent Tasks Card** (`_recent_tasks_card.html.erb`)
**Current Dummy Data:** Hardcoded array of 5 tasks

**Required Models:**
- `Task` (existing)

**Dynamic Implementation:**
```ruby
def recent_tasks
  Task.where(advertiser: current_user)
      .order(created_at: :desc)
      .limit(5)
      .map do |task|
    {
      id: task.id,
      name: task.title,
      campaign: task.campaign_name,
      completions: task.task_completions.count,
      status: task.status,
      icon_bg: platform_icon_bg(task.platform),
      icon_color: platform_icon_color(task.platform)
    }
  end
end
```

---

### 9. **Top Campaigns Card** (`_top_campaigns_card.html.erb`)
**Current Dummy Data:** Hardcoded array of 4 campaigns

**Required Models:**
- `Task` (existing)
- `CampaignMetric` (NEW)

**Dynamic Implementation:**
```ruby
def top_campaigns
  Task.where(advertiser: current_user, status: 'active')
      .left_joins(:task_completions)
      .group(:id)
      .order('COUNT(task_completions.id) DESC')
      .limit(4)
      .map do |task|
    views = CampaignImpression.where(task: task).sum(:count)
    clicks = CampaignClick.where(task: task).sum(:count)
    ctr = views > 0 ? ((clicks.to_f / views) * 100).round(2) : 0
    {
      name: task.title,
      views: views,
      ctr: ctr,
      trend: calculate_trend(task)
    }
  end
end
```

---

### 10. **Pending Approvals Card** (`_pending_approvals_card.html.erb`)
**Current Dummy Data:**
- `count: 5`
- `submissions: 23`

**Required Models:**
- `TaskCompletion` (existing) - with status enum

**Dynamic Implementation:**
```ruby
def pending_approvals_count
  TaskCompletion.joins(:task)
    .where(tasks: { advertiser: current_user }, status: 'pending')
    .count
end

def total_submissions
  TaskCompletion.joins(:task)
    .where(tasks: { advertiser: current_user })
    .count
end
```

---

### 11. **Account Status Card** (`_account_status_card.html.erb`)
**Current Dummy Data:**
- `level: 'Verified'`
- `trust_score: 95`

**Required Models:**
- `User` (existing) - with kyc_status
- `AdvertiserProfile` (NEW) - trust_score

**Dynamic Implementation:**
```ruby
def account_level
  return 'Verified' if current_user.kyc_approved?
  return 'Pending' if current_user.kyc_submitted?
  'Unverified'
end

def trust_score
  current_user.advertiser_profile&.trust_score || 0
end
```

---

### 12. **Support Card** (`_support_card.html.erb`)
**Current Dummy Data:**
- `open_tickets: 2`
- `response_time: '2 hours'`

**Required Models:**
- `SupportTicket` (NEW)

**Dynamic Implementation:**
```ruby
def open_tickets_count
  SupportTicket.where(user: current_user, status: 'open').count
end

def avg_response_time
  avg_hours = SupportTicket.where(user: current_user)
    .where.not(responded_at: nil)
    .average("EXTRACT(EPOCH FROM (responded_at - created_at)) / 3600")
  
  return 'N/A' if avg_hours.nil?
  
  if avg_hours < 1
    "#{(avg_hours * 60).round} minutes"
  elsif avg_hours < 24
    "#{avg_hours.round} hours"
  else
    "#{(avg_hours / 24).round} days"
  end
end
```

---

## 🗃️ New Models Required

### 1. `CampaignImpression`
```ruby
# Track views/impressions for campaigns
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
# Track clicks on campaigns
create_table :campaign_clicks do |t|
  t.references :advertiser, foreign_key: { to_table: :users }
  t.references :task, foreign_key: true
  t.references :earner, foreign_key: { to_table: :users }
  t.string :click_type # 'link', 'button', etc.
  t.timestamps
end
```

### 3. `CampaignSpend`
```ruby
# Track campaign spending
create_table :campaign_spends do |t|
  t.references :advertiser, foreign_key: { to_table: :users }
  t.references :task, foreign_key: true
  t.decimal :amount, precision: 10, scale: 2
  t.string :spend_type # 'completion', 'boost', etc.
  t.timestamps
end
```

### 4. `AudienceMetric`
```ruby
# Aggregated audience data
create_table :audience_metrics do |t|
  t.references :advertiser, foreign_key: { to_table: :users }
  t.integer :unique_users, default: 0
  t.integer :active_users, default: 0
  t.date :recorded_date
  t.timestamps
end
```

### 5. `ConversionMetric`
```ruby
# Daily conversion tracking
create_table :conversion_metrics do |t|
  t.references :advertiser, foreign_key: { to_table: :users }
  t.references :task, foreign_key: true
  t.decimal :rate, precision: 5, scale: 2
  t.string :period # 'daily', 'weekly', 'monthly'
  t.date :recorded_date
  t.timestamps
end
```

### 6. `SupportTicket`
```ruby
# Support ticket system
create_table :support_tickets do |t|
  t.references :user, foreign_key: true
  t.string :subject
  t.text :message
  t.integer :status, default: 0 # open, in_progress, resolved, closed
  t.datetime :responded_at
  t.timestamps
end
```

### 7. `AdvertiserProfile`
```ruby
# Extended advertiser data
create_table :advertiser_profiles do |t|
  t.references :user, foreign_key: true
  t.integer :trust_score, default: 0
  t.string :company_name
  t.string :website
  t.text :description
  t.timestamps
end
```

---

## 📦 Required Gems

### Already Installed (Good)
- `devise` - Authentication
- `pundit` - Authorization
- `sidekiq` - Background jobs
- `turbo-rails` - Real-time updates

### Recommended Additions

```ruby
# Gemfile additions

# Analytics & Tracking
gem 'ahoy_matey' # Visit & event tracking
gem 'groupdate' # Time-based grouping for charts

# Charts & Visualization (frontend already has Chart.js)

# Performance
gem 'counter_culture' # Optimized counter caches
gem 'activerecord-import' # Bulk inserts for metrics

# API & Serialization
gem 'jbuilder' # JSON responses (likely already present)

# Background Processing
gem 'sidekiq-cron' # Scheduled jobs for metrics aggregation
```

---

## 📋 Implementation Phases

### Phase 1: Core Models & Migrations
- [ ] Create `CampaignImpression` model
- [ ] Create `CampaignClick` model
- [ ] Create `CampaignSpend` model
- [ ] Create `SupportTicket` model
- [ ] Create `AdvertiserProfile` model
- [ ] Run migrations

### Phase 2: Update Task Model
- [ ] Add `campaign_name` to tasks
- [ ] Add counter caches for completions
- [ ] Add scopes for dashboard queries

### Phase 3: Update Dashboard Controller
- [ ] Replace all placeholder methods with real queries
- [ ] Add caching for expensive queries
- [ ] Add date range filtering

### Phase 4: Background Jobs
- [ ] Create `MetricsAggregationJob` - daily metrics calculation
- [ ] Create `AudienceAnalysisJob` - audience demographics
- [ ] Create `TrustScoreJob` - trust score calculation

### Phase 5: Views Update
- [ ] Update cards to handle nil/empty data gracefully
- [ ] Add loading states
- [ ] Add empty state messages

### Phase 6: Testing
- [ ] Model tests for new models
- [ ] Controller tests for dashboard
- [ ] Integration tests for full flow

---

## 🎯 Summary

| Metric | Current | Required Models | Complexity |
|--------|---------|-----------------|------------|
| Campaign Stats | Dummy | Task (existing) | Low |
| Views/Impressions | Dummy | CampaignImpression (NEW) | Medium |
| Clicks/CTR | Dummy | CampaignClick (NEW) | Medium |
| Budget/Spend | Dummy | CampaignSpend (NEW), Wallet (existing) | Low |
| Audience Data | Dummy | AudienceMetric (NEW) | High |
| Conversion Rate | Dummy | ConversionMetric (NEW) | Medium |
| Recent Tasks | Dummy | Task (existing) | Low |
| Pending Approvals | Dummy | TaskCompletion (existing) | Low |
| Account Status | Dummy | User/KYC (existing), AdvertiserProfile (NEW) | Low |
| Support Tickets | Dummy | SupportTicket (NEW) | Medium |

---

## ⚡ Quick Wins (Can implement immediately)

1. **Recent Tasks** - Already have Task model, just query it
2. **Campaign Overview** - Task status counts
3. **Pending Approvals** - TaskCompletion counts
4. **Budget Card** - Wallet balance query

---

## 🔴 High Priority (Complex but needed)

1. **CampaignImpression** - Core analytics
2. **CampaignClick** - CTR calculation
3. **AudienceMetric** - User insights

---

## 📁 Files to Modify

1. `app/controllers/advertiser/dashboard_controller.rb` - Replace dummy data
2. `app/models/task.rb` - Add associations
3. `app/models/task_completion.rb` - Add status workflow
4. `app/views/advertiser/dashboard/*.erb` - Handle nil data

---

## 📁 New Files to Create

### Models
- `app/models/campaign_impression.rb`
- `app/models/campaign_click.rb`
- `app/models/campaign_spend.rb`
- `app/models/audience_metric.rb`
- `app/models/conversion_metric.rb`
- `app/models/support_ticket.rb`
- `app/models/advertiser_profile.rb`

### Migrations
- `db/migrate/xxxx_create_campaign_impressions.rb`
- `db/migrate/xxxx_create_campaign_clicks.rb`
- `db/migrate/xxxx_create_campaign_spends.rb`
- `db/migrate/xxxx_create_audience_metrics.rb`
- `db/migrate/xxxx_create_conversion_metrics.rb`
- `db/migrate/xxxx_create_support_tickets.rb`
- `db/migrate/xxxx_create_advertiser_profiles.rb`

### Jobs
- `app/jobs/metrics_aggregation_job.rb`
- `app/jobs/audience_analysis_job.rb`

### Services
- `app/services/dashboard_analytics_service.rb`

---

**Ready for implementation when approved!**