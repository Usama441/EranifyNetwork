Rails.application.routes.draw do
  # Custom Devise routes with custom controllers
  devise_for :users, controllers: {
    registrations: 'users/registrations',
    sessions: 'users/sessions'
  }

  # Verification routes
  get 'verify', to: 'verifications#show', as: 'verify'
  post 'verify-code', to: 'verifications#verify', as: 'verify_code'
  post 'resend-code', to: 'verifications#resend', as: 'resend_code'
  post 'request-verification', to: 'verifications#request_verification', as: 'request_verification'

  # Earner Dashboard routes
  namespace :earner do
    get 'dashboard', to: 'dashboard#index', as: 'dashboard'
    resources :tasks, only: [:index, :show] do
      member do
        post :complete
        post :submit_instagram_verification
      end
    end
    resources :my_tasks, only: [:index]
    resource :wallet, only: [:show]
    resources :withdrawals, only: [:new, :create]
    resources :referrals, only: [:index]
    
    # Notifications
    resources :notifications, only: [:index, :show] do
      collection do
        post :mark_all_read
        delete :clear_all
        get :unread_count
        get :recent
      end
      member do
        post :mark_as_read
      end
    end
    
    resource :settings, only: [:show] do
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
    resource :kyc, only: [:show, :new, :create, :edit, :update], controller: 'kycs'
  end

  # OAuth callbacks
  get '/auth/:provider/callback', to: 'users/omniauth#callback'
  get '/auth/failure', to: 'users/omniauth#failure'

  # Advertiser Dashboard routes
  namespace :advertiser do
    get 'dashboard', to: 'dashboard#index', as: 'dashboard'
    
    # Campaigns
    resources :campaigns, only: [:index, :show, :edit, :update, :destroy] do
      member do
        post :pause
        post :activate
      end
    end
    
    # Campaign Drafts
    resources :campaign_drafts, only: [:index, :show, :create, :destroy] do
      member do
        post :resume
      end
      collection do
        post :discard_current
        get :check_session
      end
    end
    
    # Campaign Creation Wizard
    resources :campaign_wizard, only: [] do
      collection do
        get ':id', to: 'campaign_wizard#show', as: ''
        patch ':id', to: 'campaign_wizard#update', as: 'update'
        put ':id', to: 'campaign_wizard#update'
        post :fetch_video_data
        post :check_video_embed
      end
    end
    
    # Tasks
    resources :tasks, only: [:index, :show]
    
    # Instagram Verifications (for review)
    resources :instagram_verifications, only: [:index, :show] do
      member do
        post :approve
        post :reject
      end
    end
    
    # Finance
    get 'budget', to: 'finance#budget', as: 'budget'
    get 'deposit', to: 'finance#deposit', as: 'deposit'
    post 'deposit', to: 'finance#process_deposit'
    get 'invoices', to: 'finance#invoices', as: 'invoices'
    
    # Analytics
    get 'reports', to: 'analytics#reports', as: 'reports'
    get 'audience', to: 'analytics#audience', as: 'audience'
    
    # Support
    resources :support, only: [:index, :new, :create]
    
    # Notifications
    resources :notifications, only: [:index, :show] do
      collection do
        post :mark_all_read
        delete :clear_all
        get :unread_count
        get :recent
      end
      member do
        post :mark_as_read
      end
    end
    
    # Settings
    resource :settings, only: [:show, :update] do
      patch :update_preferences
      patch :change_password
      patch :deactivate_account
      delete :delete_account
    end
  end

  # Admin routes
  namespace :admin do
    resources :kycs, only: [:index, :show] do
      member do
        post :approve
        post :reject
      end
    end
  end

  # ============ AUTO VERIFICATION ROUTES ============
  
  # API routes for task verifications
  namespace :api do
    resources :tasks, only: [] do
      resources :verifications, only: [] do
        collection do
          post :start
          post :complete
          post :heartbeat
          post :report_seek
          post :checkpoint
          post :abandon
          get :status
        end
      end
    end
  end
  
  # Public tracking routes (no authentication required)
  get 't/:token', to: 'tracking#click', as: :tracking_click
  
  namespace :tracking do
    post 'android/install', to: 'tracking#android_install', as: :android_install
    get 'status/:token', to: 'tracking#status', as: :status
  end

  # Set landing page as root
  root 'pages#landing'
  
  # Optional: explicit landing page route
  get 'landing', to: 'pages#landing'
end
