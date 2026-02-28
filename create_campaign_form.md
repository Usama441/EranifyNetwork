1. Wizard Flow Overview
StepNamePurpose
1Platform SelectionChoose engagement platform
2Task TypeFiltered actions based on platform
3Task DetailsTitle, link, instructions
4Audience & QuantityUsers, limits, targeting
5TimingStart and end date scheduling
6Budget & ReviewAuto cost calculation and balance check
7Verification SettingsProof and approval configuration
2. Step Details
Step 1 – Platform Selection: Card-based UI (Instagram, TikTok, YouTube, Android, iOS, Website,
Google Maps). Step 2 – Task Type: Dynamically filtered based on selected platform. Step 3 – Task
Details: Task title (auto-suggested), task link, instructions textarea. Step 4 – Audience & Quantity:
Total users, daily limit per user, target country (optional). Step 5 – Timing: Start date, end date with
validation (end > start). Auto scheduling of campaign status. Step 6 – Budget & Review: Cost per
user (from rate table), total budget auto-calculated, balance check. Step 7 – Verification Settings:
Proof required toggle, proof type dropdown, manual approval toggle.
3. Verification System
Proof Required Toggle – Enables submission requirement. Proof Type Options: • Screenshot •
Username Text • Email Used • Time-Based Tracking • No Proof (Auto Verify) Manual Approval
Toggle – Sends submissions to admin review queue.
4. Timing & Status Logic
Campaign Status States: • Scheduled – Before start date • Active – Between start and end date •
Completed – When slots filled • Expired – After end date Background jobs activate and expire
campaigns automatically.
5. Dynamic LogicPlatform → Allowed Task Types mapping ensures only valid combinations. Frontend filtering
improves UX. Backend validation prevents bypass. Budget is calculated using admin-defined rate
table. Campaign auto-pauses when user slots are filled.

This document provides a complete implementation plan for the Earnyfy Campaign Creation
System, including UX wizard flow, timing automation, verification logic, background jobs, required
Ruby gems, and scalable backend architecture.
1. Campaign Creation Wizard Flow
Step Name Key Elements
1 Platform Selection Card UI, single selection
2 Task Type Dynamic filtered options
3 Task Details Title, link, instructions
4 Audience & Quantity Users, daily limit, country
5 Timing Start date, end date
6 Budget & Review Auto cost calculation
7 Verification Proof type, manual approval
2. Flow Diagram
Platform
↓
Task Type (Filtered)
↓
Task Details + Instructions
↓
Audience & Quantity
↓
Timing (Start / End)
↓
Budget Auto Calculation
↓
Verification Settings
↓
Review & Create Campaign
3. Timing & Status Automation
Campaign status states: • Scheduled – Before start date • Active – Between start and end date •
Completed – When slots filled • Expired – After end date Background jobs automatically activate
and expire campaigns.
4. Verification System
Proof Required Toggle Proof Types: • Screenshot • Username Text • Email Used • Time-Based
Tracking • No Proof (Auto Verify) Manual Approval Toggle routes submissions to admin review
queue.
5. Required Ruby Gems & Tools
Purpose Tool/Gem
Background Jobs Sidekiq
Job Scheduling sidekiq-cron
State Machine AASM
Money Handling money-rails
File Upload Active Storage
Form Wizard Wicked (optional)
Rate Limiting rack-attack
Analytics (future) groupdate
6. Background Jobs Architecture
CampaignCreateJob – Schedules activation and expiration jobs. CampaignActivateJob – Sets
status to active at start_date. CampaignExpireJob – Sets status to expired at end_date.
CampaignCompletionJob – Marks campaign completed when slots filled. ProofReviewJob –
Handles manual verification queue.
7. Database Schema (Core Fields)
Field Type
title string
platform string
task_types jsonb
task_link text
instructions text
total_users integer
remaining_slots integer
daily_limit integer
target_country string
start_date datetime
end_date datetime
cost_per_user decimal
total_budget decimal
proof_required boolean
proof_type string
manual_approval boolean
status string
8. Performance & Scalability Strategy
Use remaining_slots column instead of COUNT queries. Apply counter cache for submissions. Auto
pause campaigns when slots reach zero. Use Redis with Sidekiq for high throughput.
9. Implementation Phases
Phase Deliverables
Phase 1 Campaign model, DB schema, AASM status
Phase 2 Wizard UI (steps + validations)
Phase 3 Budget auto calculation + rate table
Phase 4 Sidekiq setup + scheduling jobs
Phase 5 Verification system + proof upload
Phase 6 Admin controls + analytics