RSpec.describe ActionController::ProblemDetails::Configuration do
  let(:configuration) { ActionController::ProblemDetails.configuration }

  it "defaults the instance to the request's original fullpath" do
    request = double(original_fullpath: "/api/v1/items")
    expect(configuration.default_instance.call(request)).to eq("/api/v1/items")
  end

  it "includes the built-in mappings by default" do
    expect(configuration.error_mappings.map(&:class_name)).to include("ActiveRecord::RecordNotFound")
  end

  it "drops the built-in mappings when default_error_mappings is false" do
    configuration.default_error_mappings = false
    expect(configuration.error_mappings).to be_empty
  end

  describe "#map_error" do
    it "appends custom mappings after the built-in ones" do
      configuration.map_error "Timeout::Error", type: :timeout, status: 504
      expect(configuration.error_mappings.last.class_name).to eq("Timeout::Error")
      expect(configuration.error_mappings.first.class_name).to eq("ActiveRecord::RecordNotFound")
    end

    it "is reachable through ActionController::ProblemDetails.configure" do
      ActionController::ProblemDetails.configure do |config|
        config.map_error "Timeout::Error", type: :timeout, status: 504
      end
      expect(configuration.error_mappings.map(&:type)).to include(:timeout)
    end
  end

  describe "#documents_path" do
    it "returns nil outside of Rails" do
      expect(configuration.documents_path).to be_nil
    end

    it "returns the configured path as a Pathname" do
      configuration.documents_path = "/srv/app/docs/problems"
      expect(configuration.documents_path).to eq(Pathname.new("/srv/app/docs/problems"))
    end

    it "defaults to Rails.root/app/problems under Rails" do
      root = Pathname.new("/srv/app")
      stub_const("Rails", double(root: root))
      expect(configuration.documents_path).to eq(root.join("app", "problems"))
    end
  end
end
