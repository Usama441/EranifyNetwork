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
    resources :tasks, only: [:index, :show]
    resources :my_tasks, only: [:index]
    resource :wallet, only: [:show]
    resources :withdrawals, only: [:new, :create]
    resources :referrals, only: [:index]
    resource :settings, only: [:show, :update]
  end

  # Advertiser Dashboard routes
  namespace :advertiser do
    get 'dashboard', to: 'dashboard#index', as: 'dashboard'
  end

  # Set landing page as root
  root 'pages#landing'
  
  # Optional: explicit landing page route
  get 'landing', to: 'pages#landing'
end
