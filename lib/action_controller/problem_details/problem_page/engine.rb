module ActionController
  module ProblemDetails
    module ProblemPage
      class Engine < ::Rails::Engine
        # The engine lives inside lib/, so resolve the engine root to this
        # directory instead of walking up looking for config.ru.
        def self.find_root(from)
          Pathname.new(from)
        end

        isolate_namespace ActionController::ProblemDetails::ProblemPage
      end
    end
  end
end
