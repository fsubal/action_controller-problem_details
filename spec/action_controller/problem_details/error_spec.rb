RSpec.describe ActionController::ProblemDetails::Error do
  it "carries a Problem built from its arguments" do
    error = described_class.new(status: 422, type: :validation_failed, detail: "Name can't be blank", balance: 30)
    expect(error.problem.status).to eq(422)
    expect(error.problem.type).to eq(:validation_failed)
    expect(error.problem.extensions).to eq(balance: 30)
  end

  it "uses detail as the exception message" do
    expect(described_class.new(status: 404, detail: "No such item").message).to eq("No such item")
  end

  it "falls back to the status phrase as the exception message" do
    expect(described_class.new(status: 404).message).to eq("Not Found")
  end

  it "has no derived type slug itself" do
    expect(described_class.new(status: 500).problem.type).to be_nil
  end

  describe "subclasses" do
    before do
      stub_const("PaymentRequiredError", Class.new(described_class))
      stub_const("Billing::OutOfStockError", Class.new(described_class))
    end

    it "derives the type slug from the class name" do
      expect(PaymentRequiredError.new(status: 402).problem.type).to eq(:payment_required)
    end

    it "demodulizes namespaced class names" do
      expect(Billing::OutOfStockError.new(status: 409).problem.type).to eq(:out_of_stock)
    end

    it "lets an explicit type win over the derived slug" do
      expect(PaymentRequiredError.new(status: 402, type: :pay_up).problem.type).to eq(:pay_up)
    end
  end

  describe ".from_model" do
    it "builds an error wrapping Problem.from_model" do
      record = double(
        errors: double(
          messages: { name: ["can't be blank"] },
          full_messages: ["Name can't be blank"]
        )
      )
      error = described_class.from_model(record)
      expect(error.problem.status).to eq(422)
      expect(error.problem.type).to eq(:validation_failed)
      expect(error.problem.extensions[:errors]).to eq([{ pointer: "#/name", detail: "can't be blank" }])
      expect(error.message).to eq("Name can't be blank")
    end
  end
end
