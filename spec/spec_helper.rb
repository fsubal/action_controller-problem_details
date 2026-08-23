require "bundler/setup"
require "action_controller/problem_details"
require "i18n"

I18n.enforce_available_locales = false

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = ".rspec_status"

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.before do
    ActionController::ProblemDetails.instance_variable_set(:@configuration, nil)
    ActionController::ProblemDetails::TypeUrl.reset!
  end
end
