Rails.application.routes.draw do
  resources :items, only: [:show, :create]
  mount ActionController::ProblemDetails::ProblemPage::Engine, at: "/problems"
end
