Rails.application.routes.draw do
  root "simulations#index"
  resources :simulations, only: %i[ index create show destroy ]
  resources :checklists, only: %i[ new create show ]
  get "premissas", to: "pages#premises", as: :premises
  get "cronograma", to: "pages#timeline", as: :timeline

  get "up" => "rails/health#show", as: :rails_health_check
end
