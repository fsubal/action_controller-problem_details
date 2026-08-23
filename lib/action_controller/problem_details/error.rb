module ActionController
  module ProblemDetails
    # Exception carrying a Problem. Raise it from a controller that
    # includes ControllerMethods to respond with application/problem+json.
    #
    # Subclasses get their type slug derived from the class name when
    # `type:` is not given ("PaymentRequiredError" => :payment_required).
    class Error < StandardError
      attr_reader :problem

      def initialize(status:, type: nil, title: nil, detail: nil, instance: nil, **extensions)
        @problem = Problem.new(
          status: status,
          type: type || self.class.derived_type_slug,
          title: title,
          detail: detail,
          instance: instance,
          extensions: extensions
        )
        super(detail || @problem.status_phrase)
      end

      def self.from_model(record, **options)
        problem = Problem.from_model(record, **options)
        new(
          status: problem.status,
          type: problem.type,
          title: problem.title,
          detail: problem.detail,
          instance: problem.instance,
          **problem.extensions
        )
      end

      def self.derived_type_slug
        return nil if self == Error || name.nil?

        name.demodulize.underscore.sub(/_error\z/, "").to_sym
      end
    end
  end
end
