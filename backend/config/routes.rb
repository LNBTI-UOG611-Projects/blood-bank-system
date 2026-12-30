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
      post   "auth/register/sponsor", to: "sponsor/registrations#create"

      # P3: every logged-in user's own profile and password
      get   "profile",          to: "profiles#show"
      patch "profile",          to: "profiles#update"
      patch "profile/password", to: "profiles#password"

      # Medical Officer In-Charge: own bank only (FR-07, FR-09, FR-36 – FR-39)
      namespace :medical_officer do
        get "dashboard", to: "dashboard#show"
        resources :donors, only: %i[index show update]
        resources :candidates, only: :index
        resources :campaigns, only: %i[index show create] do
          member do
            post :deliver
            post :retry_failed
            post :cancel
            post :reply
          end
        end
        resources :camps, only: :index do
          member do
            post :approve
            post :reject
          end
        end
      end

      # Blood Bank Manager: own bank only (FR-18, FR-28, FR-29, FR-33, FR-41)
      namespace :bank_manager do
        get "dashboard", to: "dashboard#show"
        resources :blood_units, only: :index
        resources :blood_requests, only: :index do
          member { post :change_priority }
        end
        resources :reservations, only: :index do
          member { post :release }
        end
        resources :audit_events, only: :index
      end

      namespace :hospital_requester do
        resources :blood_requests, path: "requests", only: %i[index show create] do
          member { post :cancel }
        end
        get "stock", to: "stock#index"
        get "profile", to: "profile#show"
      end

      namespace :technician do
        get "dashboard", to: "dashboard#show"
        resources :donors, only: :index
        resources :donations, only: %i[index create]
        resources :blood_units, only: %i[index show create] do
          member do
            post :screening
            post :discard
          end
        end
        resources :blood_requests, only: %i[index show] do
          member { post :reserve }
        end
        resources :issues, only: %i[index create] do
          member { post :confirm }
        end
        resources :deferrals, only: %i[index create]
      end

      namespace :sponsor do
        post "registrations", to: "registrations#create"
        get "dashboard", to: "dashboard#show"
        resource :profile, only: %i[show update], controller: "profile"
        resources :camps, only: %i[index show]
        resources :offers, only: %i[index show create update] do
          member { post :withdraw }
        end
      end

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

        # FR-45: versions of the synthetic rules (drafts can be edited, one version is active)
        resources :rule_sets, only: %i[index show create update destroy] do
          member { post :activate }
        end

        resources :hospital_bank_links, only: %i[index create] do
          member { post :deactivate }
        end

        # Admin dashboard home numbers
        get "stats", to: "stats#show"

        # FR-43: audit log, read-only
        resources :audit_events, only: :index
      end
      
      namespace :camp_manager do
        get "dashboard", to: "dashboard#show"

        # FR-08, FR-09: plan camps, submit for approval
        resources :camps, only: %i[index create update] do
          member { post :submit }
        end

        # FR-10: who pre-registered for my blood bank's camps
        resources :registrations, only: :index
        
        # FR-09: record the outcome of a published camp
        resources :outcomes, only: %i[index update]
        
        # FR-36..FR-39: camp SMS notices (simulated gateway)
        resources :sms_notices, only: %i[index create]
        
        # FR-12: sponsor offers for my blood bank's camps
        resources :sponsorships, only: :index do
          member { post :decide }
        end
      end

      namespace :donor do
        # FR-05, FR-37: donor profile and SMS preferences
        resource :profile, only: %i[show create update], controller: "profile"
        resource :sms_preferences, only: %i[show update], controller: "sms_preferences"

        # FR-10: pre-register for a published camp, cancel my booking
        resources :appointments, only: %i[index create] do
          member { post :cancel }
        end

        resources :donations, only: :index
        
        # FR-38: camp notices I received, and my replies
        resources :sms_messages, only: :index do
          member { post :respond }
        end
      end

      # Public list of published camps (no login, no personal data)
      get "camps/published", to: "camps#published"
    end
  end
  # Defines the root path route ("/")
  # root "posts#index"
end