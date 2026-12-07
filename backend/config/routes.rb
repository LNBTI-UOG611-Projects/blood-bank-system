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
        get "users", to: "users#index"
      end
    end
  end
  # Defines the root path route ("/")
  # root "posts#index"
end
