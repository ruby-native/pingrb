Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  post "webhooks/:parser_type/:token", to: "webhooks#create", as: :webhook

  resources :sources, only: %i[index show new edit create update destroy] do
    member do
      post :rotate
      post :regenerate_signing_secret
    end
  end
  resources :projects, only: %i[show edit update destroy]
  resources :devices, only: %i[index destroy] do
    member { post :test }
  end
  resource :registration, only: %i[new create]
  resource :account, only: %i[show destroy] do
    get :delete
  end

  namespace :admin do
    resource :dashboard, only: :show
  end

  get "privacy", to: "home#privacy", as: :privacy
  get "support", to: "home#support", as: :support
  root "home#show"

  direct(:ios_app) { "https://apps.apple.com/app/id6768401822" }
  direct(:android_app) { "https://play.google.com/store/apps/details?id=com.pingrb.rubynative" }

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
