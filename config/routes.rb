Rails.application.routes.draw do
  # Health check (load balancer, uptime monitor)
  get "up" => "rails/health#show", as: :rails_health_check

  # Autentykacja
  get  "login",  to: "sessions#new",     as: :login
  post "login",  to: "sessions#create"
  delete "logout", to: "sessions#destroy", as: :logout

  # Konwersacje i wiadomości
  resources :conversations, only: [:index, :show, :create, :destroy] do
    resources :messages, only: [:create]
  end

  # Root — przekierowanie na konwersacje (wymaga logowania)
  root "conversations#index"
end
