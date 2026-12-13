Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
  namespace :api do
    namespace :v1 do
      get "health", to: "health#show"
      post   "auth/login",  to: "sessions#create"
      delete "auth/logout", to: "sessions#destroy"
      get    "auth/me",       to: "sessions#show"
      post   "auth/register", to: "registrations#create"

      namespace :admin do
        # FR-02: account management
        resources :users, only: %i[index show create update] do
          member do
            post :disable
            post :enable
            post :reset_password
          end
        end

        # FR-02: blood banks, hospitals and which bank each hospital may use
        resources :institutions, only: %i[index show create update] do
          member do
            post :deactivate
            post :activate
          end
        end

        resources :hospital_bank_links, only: %i[index create] do
          member { post :deactivate }
        end

        # FR-43: audit log, read-only
        resources :audit_events, only: :index
      end
      
      namespace :camp_manager do
        # FR-08, FR-09: plan camps, submit for approval
        resources :camps, only: %i[index create update] do
          member { post :submit }
        end
      end

      namespace :donor do
        # FR-05, FR-37: donor profile and SMS preferences
        resource :profile, only: %i[show create update], controller: "profile"
        resource :sms_preferences, only: %i[show update], controller: "sms_preferences"
      end
    end
  end
  # Defines the root path route ("/")
  # root "posts#index"
end
