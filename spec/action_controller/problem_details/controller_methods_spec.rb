RSpec.describe ActionController::ProblemDetails::ControllerMethods do
  def build_controller_class
    Class.new do
      class << self
        def handlers
          @handlers ||= []
        end

        def rescue_from(klass, &block)
          handlers << [klass, block]
        end
      end

      attr_reader :rendered

      private

      def render_problem_details(problem)
        @rendered = problem
      end
    end
  end

  it "registers the gem's Error last so it wins rescue_from's reverse-order lookup" do
    controller_class = build_controller_class
    controller_class.include(described_class)
    expect(controller_class.handlers.last.first).to eq(ActionController::ProblemDetails::Error)
  end

  it "skips mappings whose exception class is not defined" do
    controller_class = build_controller_class
    controller_class.include(described_class)
    # ActiveRecord isn't loaded in this spec suite, so only the gem's own
    # Error should be registered.
    expect(controller_class.handlers.map(&:first)).to eq([ActionController::ProblemDetails::Error])
  end

  it "registers resolvable custom mappings" do
    stub_const("FakeTimeoutError", Class.new(StandardError))
    ActionController::ProblemDetails.configure do |config|
      config.map_error "FakeTimeoutError", type: :timeout, status: 504
    end

    controller_class = build_controller_class
    controller_class.include(described_class)
    expect(controller_class.handlers.map(&:first)).to eq([FakeTimeoutError, ActionController::ProblemDetails::Error])
  end

  it "renders the mapped problem when the handler runs" do
    stub_const("FakeTimeoutError", Class.new(StandardError))
    ActionController::ProblemDetails.configure do |config|
      config.map_error "FakeTimeoutError", type: :timeout, status: 504
    end

    controller_class = build_controller_class
    controller_class.include(described_class)
    controller = controller_class.new

    _klass, handler = controller_class.handlers.first
    controller.instance_exec(FakeTimeoutError.new("boom"), &handler)
    expect(controller.rendered.status).to eq(504)
    expect(controller.rendered.type).to eq(:timeout)
  end

  it "renders the problem carried by the gem's Error" do
    controller_class = build_controller_class
    controller_class.include(described_class)
    controller = controller_class.new

    _klass, handler = controller_class.handlers.last
    error = ActionController::ProblemDetails::Error.new(status: 402, detail: "Pay up")
    controller.instance_exec(error, &handler)
    expect(controller.rendered.status).to eq(402)
    expect(controller.rendered.detail).to eq("Pay up")
  end
end
