Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      # Identity (FR-01/FR-02)
      post   "auth/login",          to: "auth#login"
      delete "auth/logout",         to: "auth#logout"
      get    "auth/me",             to: "auth#me"
      post   "auth/password/forgot", to: "auth#request_reset"
      post   "auth/password/reset",  to: "auth#reset_password"

      post "register/donor",   to: "registrations#donor"
      post "register/sponsor", to: "registrations#sponsor"
      get  "public/blood_banks", to: "registrations#blood_banks"

      # Donor / sponsor self-service
      scope "me", controller: :me do
        get   "donor",          action: :donor_profile
        patch "donor",          action: :update_donor_profile
        get   "donations"
        get   "messages"
        post  "messages/:id/respond", action: :respond_to_message
        get   "registrations"
        get   "sponsor",        action: :sponsor_profile
        patch "sponsor",        action: :update_sponsor_profile
      end

      get "dashboard", to: "dashboard#show"
      get "stock",     to: "stock#show"
      get "stock/banks", to: "stock#banks"

      resources :camps, only: %i[index show create update] do
        member do
          post :submit
          post :approve
          post :reject
          post :complete
          post :cancel
          get  :registrations
          post :register
          delete :register, action: :unregister
          patch "registrations/:registration_id", action: :mark_attendance
        end
      end

      resources :sponsorship_offers, only: %i[index show create update] do
        member do
          post :withdraw
          post :accept
          post :decline
          post :fulfil
        end
      end

      resources :donors, only: %i[index show create update] do
        member do
          post :defer
        end
      end

      resources :donations, only: %i[index create] do
        member do
          post :screening
        end
      end

      resources :blood_units, only: %i[index show create] do
        member do
          post :discard
          post :quarantine
          post :revalidate
        end
      end

      resources :hospital_requests, only: %i[index show create] do
        member do
          post :review
          post :reject
          post :cancel
          post :priority
          post :reserve
          get  :candidates
        end
      end

      resources :reservations, only: [] do
        member do
          post :release
        end
      end

      resources :issues, only: %i[index create] do
        member do
          post :confirm
        end
      end

      resources :campaigns, only: %i[index show create] do
        collection { get :candidates }
        member do
          post :confirm
          post :dispatch, action: :dispatch_messages
        end
      end

      namespace :admin do
        resources :users, only: %i[index create update] do
          member do
            post :disable
            post :enable
            post :reset_password
          end
        end
        resources :institutions, only: %i[index create update] do
          member do
            post :link
          end
        end
        resources :rule_sets, only: %i[index create] do
          member do
            post :activate
          end
        end
        resources :audit_events, only: :index
      end
    end
  end
end
