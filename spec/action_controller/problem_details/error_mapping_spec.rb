RSpec.describe ActionController::ProblemDetails::ErrorMapping do
  describe "#exception_class" do
    it "resolves a defined class" do
      mapping = described_class.new("ArgumentError", type: :bad_input, status: 400)
      expect(mapping.exception_class).to eq(ArgumentError)
    end

    it "returns nil for an undefined class" do
      mapping = described_class.new("NoSuch::Gem::Error", type: :nope, status: 500)
      expect(mapping.exception_class).to be_nil
    end
  end

  describe "#problem_for" do
    it "builds a problem from type/status/detail" do
      mapping = described_class.new("ArgumentError", type: :bad_input, status: 400, detail: "Bad input")
      problem = mapping.problem_for(ArgumentError.new("ignored"))
      expect(problem.status).to eq(400)
      expect(problem.type).to eq(:bad_input)
      expect(problem.detail).to eq("Bad input")
    end

    it "delegates to the block when given" do
      mapping = described_class.new("ArgumentError", type: :bad_input, status: 400) { |exception|
        ActionController::ProblemDetails::Problem.new(status: 400, detail: exception.message)
      }
      expect(mapping.problem_for(ArgumentError.new("boom")).detail).to eq("boom")
    end
  end

  describe ".defaults" do
    it "maps ActiveRecord and ActionController exceptions" do
      expect(described_class.defaults.map(&:class_name)).to eq([
                                                                 "ActiveRecord::RecordNotFound",
                                                                 "ActiveRecord::RecordInvalid",
                                                                 "ActionController::ParameterMissing"
                                                               ])
    end
  end
end
