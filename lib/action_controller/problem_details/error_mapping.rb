module ActionController
  module ProblemDetails
    # One entry of the exception-to-problem registry. The exception class
    # is held as a String and resolved lazily with safe_constantize, so
    # mappings for gems that aren't installed (e.g. ActiveRecord) are
    # silently skipped.
    class ErrorMapping
      attr_reader :class_name, :type, :status, :detail

      def initialize(class_name, type:, status:, detail: nil, &block)
        @class_name = class_name.to_s
        @type = type
        @status = status
        @detail = detail
        @block = block
      end

      def exception_class
        @class_name.safe_constantize
      end

      def problem_for(exception)
        return @block.call(exception) if @block

        Problem.new(status: status, type: type, detail: detail)
      end

      def self.defaults
        @defaults ||= [
          new("ActiveRecord::RecordNotFound", type: :not_found, status: 404),
          new("ActiveRecord::RecordInvalid", type: :validation_failed, status: 422) { |exception|
            Problem.from_model(exception.record)
          },
          new("ActionController::ParameterMissing", type: :parameter_missing, status: 400) { |exception|
            Problem.new(status: 400, type: :parameter_missing, detail: exception.message)
          }
        ].freeze
      end
    end
  end
end
