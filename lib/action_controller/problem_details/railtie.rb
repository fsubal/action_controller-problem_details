require "action_controller/problem_details/problem_page/engine"

module ActionController
  module ProblemDetails
    class Railtie < Rails::Railtie
      railtie_name :action_controller_problem_details

      initializer "action_controller_problem_details.renderer" do
        ActiveSupport.on_load(:action_controller) do
          require "action_controller/problem_details/renderer"
        end
      end

      initializer "action_controller_problem_details.i18n" do |app|
        app.config.i18n.load_path += Dir[File.expand_path("locales/*.yml", __dir__)]
      end
    end
  end
end
