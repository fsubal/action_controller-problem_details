module ActionController
  module ProblemDetails
    # Include this in a controller (typically ApplicationController) to
    # rescue ProblemDetails::Error and the configured exception mappings
    # into application/problem+json responses.
    #
    # Inclusion is deliberately explicit (no automatic on_load hook):
    # rescue_from changes response behavior, so opting in is the contract.
    #
    # Mappings are read at include time — configure the gem in an
    # initializer (before controllers are autoloaded). The gem's own Error
    # is registered last so it always wins rescue_from's reverse-order
    # lookup, even when a mapping targets an ancestor class.
    module ControllerMethods
      extend ActiveSupport::Concern

      included do
        ActionController::ProblemDetails.configuration.error_mappings.each do |mapping|
          exception_class = mapping.exception_class
          next unless exception_class

          rescue_from(exception_class) do |exception|
            render_problem_details(mapping.problem_for(exception))
          end
        end

        rescue_from(ActionController::ProblemDetails::Error) do |exception|
          render_problem_details(exception.problem)
        end
      end

      private

      def render_problem_details(problem)
        render problem: problem, status: problem.status
      end
    end
  end
end
