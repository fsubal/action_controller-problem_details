require_relative "lib/action_controller/problem_details/version"

Gem::Specification.new do |spec|
  spec.name        = "action_controller-problem_details"
  spec.version     = ActionController::ProblemDetails::VERSION
  spec.authors     = ["fsubal"]
  spec.email       = ["fsubal@users.noreply.github.com"]
  spec.homepage    = "https://github.com/fsubal/action_controller-problem_details"
  spec.summary     = "RFC 9457 Problem Details for Rails APIs"
  spec.description = "A Rails plugin that renders RFC 9457 Problem Details (application/problem+json) error responses, with rescue_from integration, ActiveModel error conversion, i18n titles, and a mountable engine that serves per-error-type documentation."
  spec.license     = "MIT"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.require_paths = ["lib"]

  spec.required_ruby_version = ">= 2.7.0"

  spec.add_dependency "railties", ">= 6.0"
  spec.add_dependency "actionpack", ">= 6.0"

  spec.add_development_dependency "rake"
  spec.add_development_dependency "rspec"
  spec.add_development_dependency "rails"
  spec.add_development_dependency "kramdown"
end
