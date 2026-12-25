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
    end
  end
end
