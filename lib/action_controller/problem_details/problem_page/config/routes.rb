ActionController::ProblemDetails::ProblemPage::Engine.routes.draw do
  root to: "problems#index"
  get ":slug", to: "problems#show", as: :problem, constraints: { slug: /[a-z0-9_-]+/ }
end
