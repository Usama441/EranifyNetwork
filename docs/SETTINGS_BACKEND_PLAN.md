# Settings Page - Backend Integration Plan

## Document Information
| Field | Value |
|-------|-------|
| **Created** | February 21, 2026 |
| **Status** | Planning |
| **Scope** | Settings Page Backend Integration |

---

## 1. Current State Analysis

### ✅ What We Have (Ready):

| Category | Item | Status |
|----------|------|--------|
| **Gems** | Devise (Auth) | ✅ Installed |
| **Gems** | Pundit (Authorization) | ✅ Installed |
| **Gems** | ActiveStorage Validations | ✅ Installed |
| **Gems** | Image Processing | ✅ Installed |
| **Models** | User | ✅ Complete |
| **Models** | KYC | ✅ Complete |
| **Models** | Notification | ✅ Complete |
| **Models** | Withdrawal | ✅ Complete |
| **Models** | Wallet | ✅ Complete |
| **Controller** | SettingsController | ⚠️ Basic (only show/update) |
| **Jobs** | StreakExpirationJob | ✅ Ready |
| **Jobs** | KycReminderJob | ✅ Ready |

### ❌ What We Need (Missing):

| Section | Missing Items |
|---------|--------------|
| **Profile** | Avatar upload, username field, DOB field, gender field |
| **Security** | Password change action, Session management |
| **Notifications** | UserPreference model, notification settings storage |
| **Connected Accounts** | Google OAuth only |
| **Payment** | Link to KYC payment methods |
| **Preferences** | Language/currency/theme storage |
| **Privacy** | Privacy settings model |
| **Danger Zone** | Deactivate/Delete account actions |

---

## 2. Implementation Plan by Section

### 2.1 Profile Section

**Current Controller:**
```ruby
def user_params
  params.require(:user).permit(:full_name, :phone, :email)
end
```

**Needs:**
- Add fields: `first_name`, `last_name`, `username`, `date_of_birth`, `gender`, `address`
- ActiveStorage for avatar upload

**Migration:**
```ruby
class AddProfileFieldsToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :username, :string
    add_column :users, :date_of_birth, :date
    add_column :users, :gender, :string
    add_column :users, :address, :text
    add_index :users, :username, unique: true
  end
end
```

**Model Update:**
```ruby
# In User model
has_one_attached :avatar

validates :username, uniqueness: true, allow_nil: true
```

---

### 2.2 Security Section

**Needs:**
- Password change action
- Session tracking (logout devices)
- ~~2FA~~ (Deferred - implement later)

**Migration:**
```ruby
class CreateUserSessions < ActiveRecord::Migration[8.0]
  def change
    create_table :user_sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :session_id, null: false
      t.string :ip_address
      t.string :user_agent
      t.string :device_name
      t.datetime :last_active
      t.timestamps
    end
    
    add_index :user_sessions, :session_id, unique: true
  end
end
```

**Controller Actions:**
```ruby
def change_password
  # Password change logic
end

def logout_all_devices
  # Invalidate all sessions except current
end
```

---

### 2.3 Notifications Section

**Needs:**
- UserPreference model
- Toggle settings per notification type

**Migration:**
```ruby
class CreateUserPreferences < ActiveRecord::Migration[8.0]
  def change
    create_table :user_preferences do |t|
      t.references :user, null: false, foreign_key: true
      
      # Notification Settings
      t.boolean :email_notifications, default: true
      t.boolean :push_notifications, default: false
      t.boolean :marketing_emails, default: true
      t.boolean :task_reminders, default: true
      t.boolean :withdrawal_notifications, default: true
      t.boolean :referral_notifications, default: true
      
      # App Preferences
      t.string :language, default: 'en'
      t.string :currency, default: 'PKR'
      t.string :theme, default: 'dark'
      
      # Privacy Settings
      t.boolean :profile_visible, default: true
      t.boolean :show_activity_status, default: true
      
      t.timestamps
    end
  end
end
```

---

### 2.4 Connected Accounts Section

**Needs:**
- Google OAuth only (Facebook & Apple removed)
- SocialAccount model

**Gems to Add:**
```ruby
# In Gemfile
gem 'omniauth'
gem 'omniauth-google-oauth2'
```

**Migration:**
```ruby
class CreateSocialAccounts < ActiveRecord::Migration[8.0]
  def change
    create_table :social_accounts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :provider, null: false  # google only
      t.string :uid, null: false
      t.string :email
      t.string :name
      t.json :raw_data
      t.timestamps
    end
    
    add_index :social_accounts, [:provider, :uid], unique: true
  end
end
```

**Devise Config:**
```ruby
# In config/initializers/devise.rb
config.omniauth :google_oauth2, 
  ENV['GOOGLE_CLIENT_ID'], 
  ENV['GOOGLE_CLIENT_SECRET']
```

---

### 2.5 Payment Section

**Needs:**
- Use existing KYC payment methods
- Display from KYC model

**No Migration Needed** - KYC already has:
- `payment_method` (jazzcash, easypaisa, bank)
- `account_title`
- `account_number`
- `iban`

---

### 2.6 Preferences Section

**Needs:**
- Language, currency, theme fields (in UserPreference)

**Already included in UserPreference migration above**

---

### 2.7 Privacy Section

**Needs:**
- Privacy toggles (in UserPreference)

**Already included in UserPreference migration above**

---

### 2.8 Danger Zone Section

**Needs:**
- Deactivate account action
- Delete account action
- Soft delete support

**Migration:**
```ruby
class AddSoftDeleteToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :deleted_at, :datetime
    add_column :users, :deactivated_at, :datetime
    add_index :users, :deleted_at
  end
end
```

**Model Concern:**
```ruby
# app/models/concerns/soft_deletable.rb
module SoftDeletable
  extend ActiveSupport::Concern
  
  included do
    scope :active, -> { where(deleted_at: nil) }
    scope :deleted, -> { where.not(deleted_at: nil) }
  end
  
  def soft_delete!
    update!(deleted_at: Time.current)
  end
  
  def deactivate!
    update!(deactivated_at: Time.current)
  end
  
  def activate!
    update!(deactivated_at: nil)
  end
  
  def deleted?
    deleted_at.present?
  end
  
  def deactivated?
    deactivated_at.present?
  end
end
```

---

## 3. Complete Migration Order

1. `AddProfileFieldsToUsers`
2. `CreateUserPreferences`
3. `CreateUserSessions`
4. `CreateSocialAccounts`
5. `AddSoftDeleteToUsers`

---

## 4. Controller Actions Required

```ruby
class Earner::SettingsController < Earner::BaseController
  # Existing
  def show
  end
  
  def update
  end
  
  # Profile
  def update_profile
  end
  
  def update_avatar
  end
  
  # Security
  def change_password
  end
  
  def logout_all_devices
  end
  
  def revoke_session
  end
  
  # Notifications & Preferences
  def update_preferences
  end
  
  # Connected Accounts
  def connect_google
  end
  
  def disconnect_google
  end
  
  # Danger Zone
  def deactivate_account
  end
  
  def delete_account
  end
end
```

---

## 5. Routes Required

```ruby
# In config/routes.rb
namespace :earner do
  resource :settings, only: [:show, :update] do
    # Profile
    patch :update_profile
    patch :update_avatar
    
    # Security
    patch :change_password
    delete :logout_all_devices
    delete :revoke_session
    
    # Preferences
    patch :update_preferences
    
    # Connected Accounts
    get :connect_google
    delete :disconnect_google
    
    # Danger Zone
    patch :deactivate_account
    delete :delete_account
  end
end
```

---

## 6. Gems to Add

```ruby
# Gemfile additions
gem 'omniauth'
gem 'omniauth-google-oauth2'
```

---

## 7. Environment Variables Needed

```bash
# .env
GOOGLE_CLIENT_ID=your_google_client_id
GOOGLE_CLIENT_SECRET=your_google_client_secret
```

---

## 8. Files to Create/Modify

### New Files:
- `app/models/user_preference.rb`
- `app/models/social_account.rb`
- `app/models/user_session.rb`
- `app/models/concerns/soft_deletable.rb`
- `app/services/account_deletion_service.rb`

### Modified Files:
- `app/models/user.rb` - Add associations
- `app/controllers/earner/settings_controller.rb` - Add actions
- `config/routes.rb` - Add routes
- `config/initializers/devise.rb` - Add OmniAuth

---

## 9. Implementation Priority

### Phase 1 (Essential):
1. ✅ UserPreference model + migration
2. ✅ Profile fields migration
3. ✅ Soft delete migration
4. ✅ Update SettingsController

### Phase 2 (Important):
1. UserSession model
2. Password change action
3. Session management

### Phase 3 (Later):
1. Google OAuth integration
2. Avatar upload functionality

### Deferred:
- Two-Factor Authentication (2FA)

---

## 10. Summary

| Component | Status |
|-----------|--------|
| Profile Section | Migration needed |
| Security Section | Password change + Sessions |
| Notifications Section | UserPreference model |
| Connected Accounts | Google OAuth only |
| Payment Section | Use KYC data |
| Preferences Section | UserPreference model |
| Privacy Section | UserPreference model |
| Danger Zone | Soft delete concern |

---

**End of Plan**