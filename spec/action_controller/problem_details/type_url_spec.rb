RSpec.describe ActionController::ProblemDetails::TypeUrl do
  let(:request) { double(base_url: "https://api.example.com") }

  def problem_with(type)
    ActionController::ProblemDetails::Problem.new(status: 422, type: type)
  end

  it "returns nil for a nil type" do
    expect(described_class.resolve(problem_with(nil), request)).to be_nil
  end

  it "passes a String type through verbatim" do
    expect(described_class.resolve(problem_with("https://example.com/oops"), request))
      .to eq("https://example.com/oops")
  end

  context "with config.type_url_base" do
    before do
      ActionController::ProblemDetails.configure do |config|
        config.type_url_base = "https://docs.example.com/problems/"
      end
    end

    it "joins the slug onto the base, without needing the engine" do
      expect(described_class.resolve(problem_with(:validation_failed), request))
        .to eq("https://docs.example.com/problems/validation_failed")
    end
  end

  context "with the engine mounted" do
    # Mirrors the real route shape: the engine sits behind a
    # Mapper::Constraints wrapper, and the engine itself responds to #app
    # with its own internal Rack app (NOT the engine), so discovery must
    # match on the way down rather than unwrapping to the bottom.
    def mount_engine_at(path)
      engine = stub_const("ActionController::ProblemDetails::ProblemPage::Engine", Class.new)
      allow(engine).to receive(:app).and_return(double("engine internals"))
      constraints = double(app: engine)
      route = double(app: constraints, path: double(spec: path))
      other = double(app: double("dispatcher"), path: double(spec: "/items(.:format)"))
      stub_const("Rails", double(application: double(routes: double(routes: [other, route]))))
    end

    it "builds the URL from the request origin and the mount path" do
      mount_engine_at("/problems")
      expect(described_class.resolve(problem_with(:validation_failed), request))
        .to eq("https://api.example.com/problems/validation_failed")
    end

    it "strips the (.:format) suffix and a trailing slash from the mount path" do
      mount_engine_at("/api/problems/(.:format)")
      expect(described_class.resolve(problem_with(:not_found), request))
        .to eq("https://api.example.com/api/problems/not_found")
    end
  end

  context "with no engine and no type_url_base" do
    it "degrades a slug to nil (about:blank) with a warning" do
      allow(described_class).to receive(:warn)
      expect(described_class.resolve(problem_with(:validation_failed), request)).to be_nil
      expect(described_class).to have_received(:warn)
    end
  end
end
