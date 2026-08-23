RSpec.describe "ActionController::ProblemDetails.json_schema" do
  it "returns the problem+json envelope schema" do
    schema = ActionController::ProblemDetails.json_schema
    expect(schema["type"]).to eq("object")
    expect(schema["required"]).to eq(["status"])
    expect(schema["properties"].keys).to include("type", "title", "status", "detail", "instance", "errors")
  end

  it "returns a fresh copy each call" do
    first = ActionController::ProblemDetails.json_schema
    first["properties"].delete("errors")
    expect(ActionController::ProblemDetails.json_schema["properties"]).to have_key("errors")
  end
end
