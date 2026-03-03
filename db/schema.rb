# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_03_04_000000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "action_mailbox_inbound_emails", force: :cascade do |t|
    t.integer "status", default: 0, null: false
    t.string "message_id", null: false
    t.string "message_checksum", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["message_id", "message_checksum"], name: "index_action_mailbox_inbound_emails_uniqueness", unique: true
  end

  create_table "action_text_rich_texts", force: :cascade do |t|
    t.string "name", null: false
    t.text "body"
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "android_install_events", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "task_id", null: false
    t.string "install_referrer"
    t.string "package_name"
    t.datetime "click_timestamp"
    t.datetime "install_timestamp"
    t.datetime "verified_at"
    t.string "status", default: "pending"
    t.jsonb "referrer_data", default: {}
    t.string "ip_address"
    t.string "device_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["install_referrer"], name: "index_android_install_events_on_install_referrer"
    t.index ["status"], name: "index_android_install_events_on_status"
    t.index ["task_id"], name: "index_android_install_events_on_task_id"
    t.index ["user_id", "task_id"], name: "index_android_install_events_on_user_id_and_task_id", unique: true
    t.index ["user_id"], name: "index_android_install_events_on_user_id"
  end

  create_table "campaign_drafts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.jsonb "draft_data", default: {}, null: false
    t.string "current_step"
    t.string "platform"
    t.string "title"
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_campaign_drafts_on_expires_at"
    t.index ["user_id", "updated_at"], name: "index_campaign_drafts_on_user_id_and_updated_at"
    t.index ["user_id"], name: "index_campaign_drafts_on_user_id"
  end

  create_table "instagram_verifications", force: :cascade do |t|
    t.bigint "task_completion_id", null: false
    t.string "status", default: "pending"
    t.string "image_filename"
    t.boolean "full_screen", default: false
    t.boolean "timestamp_match", default: false
    t.boolean "following_detected", default: false
    t.boolean "username_match", default: false
    t.float "confidence_score", default: 0.0
    t.string "image_hash"
    t.string "extracted_username"
    t.text "error_message"
    t.jsonb "result_data", default: {}
    t.string "review_status", default: "pending"
    t.datetime "reviewed_at"
    t.bigint "reviewer_id"
    t.text "review_notes"
    t.datetime "auto_approve_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["auto_approve_at"], name: "index_instagram_verifications_on_auto_approve_at"
    t.index ["image_hash"], name: "index_instagram_verifications_on_image_hash"
    t.index ["review_status"], name: "index_instagram_verifications_on_review_status"
    t.index ["reviewer_id"], name: "index_instagram_verifications_on_reviewer_id"
    t.index ["status"], name: "index_instagram_verifications_on_status"
    t.index ["task_completion_id"], name: "index_instagram_verifications_on_task_completion_id", unique: true
  end

  create_table "kycs", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "full_name", null: false
    t.string "father_name", null: false
    t.string "cnic_number", null: false
    t.date "date_of_birth", null: false
    t.string "mobile_number", null: false
    t.text "address", null: false
    t.string "city", null: false
    t.string "province", null: false
    t.string "postal_code"
    t.string "country", default: "Pakistan", null: false
    t.string "payment_method", null: false
    t.string "account_title", null: false
    t.string "account_number", null: false
    t.string "iban"
    t.string "status", default: "not_submitted", null: false
    t.text "rejection_reason"
    t.text "admin_notes"
    t.datetime "submitted_at"
    t.datetime "reviewed_at"
    t.datetime "expires_at"
    t.bigint "reviewed_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cnic_number"], name: "index_kycs_on_cnic_number", unique: true
    t.index ["reviewed_by_id"], name: "index_kycs_on_reviewed_by_id"
    t.index ["status"], name: "index_kycs_on_status"
    t.index ["user_id"], name: "index_kycs_on_user_id", unique: true
  end

  create_table "notifications", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.text "message"
    t.string "notification_type", default: "system", null: false
    t.boolean "read", default: false
    t.json "data"
    t.string "link"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "priority", default: 1, null: false
    t.index ["priority"], name: "index_notifications_on_priority"
    t.index ["user_id", "created_at"], name: "index_notifications_on_user_id_and_created_at"
    t.index ["user_id", "read"], name: "index_notifications_on_user_id_and_read"
    t.index ["user_id"], name: "index_notifications_on_user_id"
  end

  create_table "platforms", force: :cascade do |t|
    t.string "name", null: false
    t.string "display_name", null: false
    t.text "icon_svg"
    t.string "gradient"
    t.string "color", default: "#3b82f6"
    t.boolean "active", default: true
    t.integer "sort_order", default: 0
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_platforms_on_name", unique: true
  end

  create_table "referrals", force: :cascade do |t|
    t.bigint "referrer_id", null: false
    t.bigint "referee_id", null: false
    t.string "status", default: "pending"
    t.integer "bonus_awarded", default: 0
    t.decimal "percentage_earned", precision: 12, scale: 2, default: "0.0"
    t.datetime "activated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["referee_id"], name: "index_referrals_on_referee_id", unique: true
    t.index ["referrer_id"], name: "index_referrals_on_referrer_id"
  end

  create_table "social_accounts", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "provider", null: false
    t.string "uid", null: false
    t.string "email"
    t.string "name"
    t.json "raw_data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "uid"], name: "index_social_accounts_on_provider_and_uid", unique: true
    t.index ["user_id"], name: "index_social_accounts_on_user_id"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "system_settings", force: :cascade do |t|
    t.string "key", null: false
    t.text "value"
    t.string "data_type", default: "string"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_system_settings_on_key", unique: true
  end

  create_table "task_actions", force: :cascade do |t|
    t.string "action", null: false
    t.string "display_name", null: false
    t.string "action_type"
    t.integer "default_points", default: 5
    t.bigint "platform_id", null: false
    t.boolean "active", default: true
    t.integer "sort_order", default: 0
    t.text "description"
    t.text "icon_svg"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_task_actions_on_active"
    t.index ["platform_id", "action"], name: "index_task_actions_on_platform_id_and_action", unique: true
    t.index ["platform_id"], name: "index_task_actions_on_platform_id"
  end

  create_table "task_completions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "task_id", null: false
    t.string "status", default: "pending"
    t.string "proof_url"
    t.text "submission_data"
    t.integer "points_awarded"
    t.decimal "amount_awarded", precision: 10, scale: 2
    t.datetime "completed_at"
    t.datetime "reviewed_at"
    t.bigint "reviewer_id"
    t.text "rejection_reason"
    t.string "ip_address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "views_count", default: 1, null: false
    t.string "verification_method"
    t.datetime "auto_verified_at"
    t.jsonb "verification_data", default: {}
    t.bigint "verification_token_id"
    t.bigint "video_session_id"
    t.bigint "install_event_id"
    t.index ["auto_verified_at"], name: "index_task_completions_on_auto_verified_at"
    t.index ["completed_at"], name: "index_task_completions_on_completed_at"
    t.index ["ip_address", "created_at"], name: "index_task_completions_on_ip_address_and_created_at"
    t.index ["reviewer_id"], name: "index_task_completions_on_reviewer_id"
    t.index ["status"], name: "index_task_completions_on_status"
    t.index ["task_id", "status"], name: "index_task_completions_on_task_and_status"
    t.index ["task_id"], name: "index_task_completions_on_task_id"
    t.index ["user_id", "status"], name: "index_task_completions_on_user_id_and_status"
    t.index ["user_id", "task_id"], name: "index_task_completions_on_user_id_and_task_id", unique: true
    t.index ["user_id"], name: "index_task_completions_on_user_id"
    t.index ["verification_method"], name: "index_task_completions_on_verification_method"
    t.index ["views_count"], name: "index_task_completions_on_views_count"
  end

  create_table "task_verification_tokens", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "task_id", null: false
    t.string "token", null: false
    t.datetime "clicked_at"
    t.datetime "verified_at"
    t.datetime "expires_at", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.string "device_fingerprint"
    t.string "referrer_source"
    t.string "status", default: "pending"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_task_verification_tokens_on_expires_at"
    t.index ["status"], name: "index_task_verification_tokens_on_status"
    t.index ["task_id"], name: "index_task_verification_tokens_on_task_id"
    t.index ["token"], name: "index_task_verification_tokens_on_token", unique: true
    t.index ["user_id", "task_id"], name: "index_task_verification_tokens_on_user_id_and_task_id", unique: true
    t.index ["user_id"], name: "index_task_verification_tokens_on_user_id"
  end

  create_table "tasks", force: :cascade do |t|
    t.string "title", null: false
    t.text "description"
    t.text "instructions"
    t.string "task_type", null: false
    t.string "platform"
    t.string "url"
    t.integer "reward_points", default: 0, null: false
    t.string "status", default: "active"
    t.integer "current_completions", default: 0
    t.boolean "proof_required", default: false
    t.string "proof_type"
    t.integer "estimated_time"
    t.bigint "advertiser_id"
    t.string "color", default: "#3b82f6"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "start_date"
    t.datetime "end_date"
    t.integer "daily_limit"
    t.decimal "total_budget", precision: 12, scale: 2
    t.decimal "budget_per_action", precision: 12, scale: 2
    t.boolean "manual_approval", default: false
    t.string "cover_image_url"
    t.integer "max_users"
    t.string "verification_type", default: "manual"
    t.string "video_url"
    t.integer "video_duration"
    t.string "video_platform"
    t.string "video_id"
    t.string "android_package_name"
    t.string "play_store_url"
    t.string "target_url"
    t.integer "token_expiry_hours", default: 24
    t.integer "required_watch_seconds", default: 0
    t.integer "min_watch_percentage", default: 80
    t.string "target_instagram_username"
    t.float "verification_confidence_threshold", default: 0.75
    t.index ["advertiser_id", "status"], name: "index_tasks_on_advertiser_id_and_status"
    t.index ["advertiser_id"], name: "index_tasks_on_advertiser_id"
    t.index ["android_package_name"], name: "index_tasks_on_android_package_name"
    t.index ["end_date"], name: "index_tasks_on_end_date"
    t.index ["start_date"], name: "index_tasks_on_start_date"
    t.index ["status", "task_type"], name: "index_tasks_on_status_and_task_type"
    t.index ["status"], name: "index_tasks_on_status"
    t.index ["target_instagram_username"], name: "index_tasks_on_target_instagram_username"
    t.index ["verification_type"], name: "index_tasks_on_verification_type"
  end

  create_table "user_preferences", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.boolean "email_notifications", default: true
    t.boolean "push_notifications", default: false
    t.boolean "marketing_emails", default: true
    t.boolean "task_reminders", default: true
    t.boolean "withdrawal_notifications", default: true
    t.boolean "referral_notifications", default: true
    t.string "language", default: "en"
    t.string "currency", default: "PKR"
    t.string "theme", default: "dark"
    t.boolean "profile_visible", default: true
    t.boolean "show_activity_status", default: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "two_factor_enabled", default: false
    t.index ["user_id"], name: "index_user_preferences_on_user_id"
  end

  create_table "user_sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "session_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.string "device_name"
    t.datetime "last_active"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["session_id"], name: "index_user_sessions_on_session_id", unique: true
    t.index ["user_id"], name: "index_user_sessions_on_user_id"
  end

  create_table "user_streaks", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "current_streak", default: 0
    t.integer "longest_streak", default: 0
    t.date "last_activity_date"
    t.jsonb "week_data", default: {}
    t.boolean "bonus_awarded_this_week", default: false
    t.integer "current_bonus_percentage", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_user_streaks_on_user_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "role"
    t.string "first_name"
    t.string "last_name"
    t.string "phone"
    t.string "verification_code"
    t.datetime "code_sent_at"
    t.datetime "verified_at"
    t.string "referral_code"
    t.integer "referred_by_id"
    t.string "username"
    t.date "date_of_birth"
    t.string "gender"
    t.text "address"
    t.datetime "deleted_at"
    t.datetime "deactivated_at"
    t.boolean "fraud_flagged", default: false
    t.text "fraud_reason"
    t.datetime "fraud_flagged_at"
    t.integer "risk_score", default: 0
    t.index ["deactivated_at"], name: "index_users_on_deactivated_at"
    t.index ["deleted_at"], name: "index_users_on_deleted_at"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["fraud_flagged"], name: "index_users_on_fraud_flagged"
    t.index ["referral_code"], name: "index_users_on_referral_code", unique: true
    t.index ["referred_by_id"], name: "index_users_on_referred_by_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["risk_score"], name: "index_users_on_risk_score"
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  create_table "video_watch_sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "task_id", null: false
    t.string "video_id"
    t.string "video_platform"
    t.integer "video_duration"
    t.datetime "started_at"
    t.datetime "completed_at"
    t.integer "watch_duration"
    t.decimal "watch_percentage", precision: 5, scale: 2
    t.string "session_token"
    t.string "ip_address"
    t.string "device_fingerprint"
    t.string "status", default: "started"
    t.datetime "verified_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "seek_count", default: 0
    t.datetime "seek_flagged_at"
    t.datetime "resumed_at"
    t.jsonb "checkpoint_data", default: {}
    t.datetime "last_checkpoint_at"
    t.integer "checkpoint_count", default: 0
    t.datetime "abandoned_at"
    t.index ["seek_count"], name: "index_video_watch_sessions_on_seek_count"
    t.index ["session_token"], name: "index_video_watch_sessions_on_session_token"
    t.index ["task_id"], name: "index_video_watch_sessions_on_task_id"
    t.index ["user_id", "task_id", "status"], name: "index_video_watch_sessions_on_user_id_and_task_id_and_status"
    t.index ["user_id", "task_id"], name: "index_video_watch_sessions_on_user_id_and_task_id"
    t.index ["user_id"], name: "index_video_watch_sessions_on_user_id"
  end

  create_table "wallet_transactions", force: :cascade do |t|
    t.bigint "wallet_id", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "transaction_type", null: false
    t.string "reference_type"
    t.bigint "reference_id"
    t.text "description"
    t.decimal "balance_after", precision: 12, scale: 2
    t.string "status", default: "completed"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_wallet_transactions_on_created_at"
    t.index ["reference_type", "reference_id"], name: "index_wallet_transactions_on_reference_type_and_reference_id"
    t.index ["wallet_id", "created_at"], name: "index_wallet_transactions_on_wallet_id_and_created_at"
    t.index ["wallet_id", "transaction_type"], name: "index_wallet_transactions_on_wallet_and_type"
    t.index ["wallet_id"], name: "index_wallet_transactions_on_wallet_id"
  end

  create_table "wallets", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.decimal "balance", precision: 12, scale: 2, default: "0.0"
    t.decimal "pending_balance", precision: 12, scale: 2, default: "0.0"
    t.decimal "locked_balance", precision: 12, scale: 2, default: "0.0"
    t.decimal "total_earned", precision: 12, scale: 2, default: "0.0"
    t.decimal "total_withdrawn", precision: 12, scale: 2, default: "0.0"
    t.decimal "total_referral_earned", precision: 12, scale: 2, default: "0.0"
    t.integer "total_points", default: 0
    t.string "card_number"
    t.string "card_expiry"
    t.string "card_cvv"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_wallets_on_user_id", unique: true
  end

  create_table "withdrawals", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "payment_method", null: false
    t.jsonb "payment_details", default: {}
    t.string "status", default: "pending"
    t.datetime "processed_at"
    t.bigint "processed_by_id"
    t.text "rejection_reason"
    t.string "transaction_reference"
    t.decimal "fee", precision: 10, scale: 2, default: "0.0"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["processed_by_id"], name: "index_withdrawals_on_processed_by_id"
    t.index ["status"], name: "index_withdrawals_on_status"
    t.index ["user_id", "status"], name: "index_withdrawals_on_user_id_and_status"
    t.index ["user_id"], name: "index_withdrawals_on_user_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "android_install_events", "tasks"
  add_foreign_key "android_install_events", "users"
  add_foreign_key "campaign_drafts", "users"
  add_foreign_key "instagram_verifications", "task_completions"
  add_foreign_key "instagram_verifications", "users", column: "reviewer_id"
  add_foreign_key "kycs", "users"
  add_foreign_key "kycs", "users", column: "reviewed_by_id"
  add_foreign_key "notifications", "users"
  add_foreign_key "referrals", "users", column: "referee_id"
  add_foreign_key "referrals", "users", column: "referrer_id"
  add_foreign_key "social_accounts", "users"
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "task_actions", "platforms"
  add_foreign_key "task_completions", "tasks"
  add_foreign_key "task_completions", "users"
  add_foreign_key "task_completions", "users", column: "reviewer_id"
  add_foreign_key "task_verification_tokens", "tasks"
  add_foreign_key "task_verification_tokens", "users"
  add_foreign_key "tasks", "users", column: "advertiser_id"
  add_foreign_key "user_preferences", "users"
  add_foreign_key "user_sessions", "users"
  add_foreign_key "user_streaks", "users"
  add_foreign_key "video_watch_sessions", "tasks"
  add_foreign_key "video_watch_sessions", "users"
  add_foreign_key "wallet_transactions", "wallets"
  add_foreign_key "wallets", "users"
  add_foreign_key "withdrawals", "users"
  add_foreign_key "withdrawals", "users", column: "processed_by_id"
end
