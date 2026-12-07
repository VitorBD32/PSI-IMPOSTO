UUID_V7_REGEX = /[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}/i

Rails.application.routes.draw do
  root "simulations#index"

  get "entrar", to: "sessions#new", as: :login
  post "entrar", to: "sessions#create"
  delete "sair", to: "sessions#destroy", as: :logout

  get "cadastro", to: "registrations#new", as: :signup
  post "cadastro", to: "registrations#create"
  get "cadastro/google", to: "registrations#google", as: :google_signup
  post "cadastro/google", to: "registrations#google_create"

  get "auth/google_oauth2/callback", to: "sessions#google"
  get "auth/failure", to: "sessions#failure"

  get "privacidade", to: "privacy#show", as: :privacy
  get "conta", to: "accounts#show", as: :account
  patch "conta/senha", to: "accounts#update_password", as: :account_password
  delete "conta/senha", to: "accounts#destroy_password"
  delete "conta/google", to: "accounts#unlink_google", as: :account_google
  get "conta/dados", to: "accounts#export", as: :account_export
  delete "conta", to: "accounts#destroy"

  resources :feedbacks, only: %i[ index create ]
  resources :simulations, only: %i[ index create show destroy ], constraints: { id: UUID_V7_REGEX }
  resources :municipalities, only: :index, path: "municipios"
  resources :checklists, only: %i[ new create show ], constraints: { id: UUID_V7_REGEX } do
    collection { get :preview }
  end
  get "premissas", to: "pages#premises", as: :premises
  get "cronograma", to: "pages#timeline", as: :timeline

  get "up" => "rails/health#show", as: :rails_health_check
end
