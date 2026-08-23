RSpec.describe ActionController::ProblemDetails::Problem do
  describe "#initialize" do
    it "normalizes a Symbol status to its integer code" do
      problem = described_class.new(status: :unprocessable_entity)
      expect(problem.status).to eq(422)
    end

    it "keeps an Integer status as is" do
      problem = described_class.new(status: 404)
      expect(problem.status).to eq(404)
    end

    it "raises when status is missing or unknown" do
      expect { described_class.new(status: nil) }.to raise_error(ArgumentError)
    end

    it "raises when an extension member shadows a reserved member" do
      expect {
        described_class.new(status: 422, extensions: { detail: "nope" })
      }.to raise_error(ArgumentError, /reserved/)
    end

    it "is frozen" do
      expect(described_class.new(status: 404)).to be_frozen
    end
  end

  describe "#type_slug" do
    it "returns the Symbol type" do
      expect(described_class.new(status: 404, type: :not_found).type_slug).to eq(:not_found)
    end

    it "returns nil for a String type" do
      expect(described_class.new(status: 404, type: "https://example.com/x").type_slug).to be_nil
    end
  end

  describe "#to_h" do
    it "omits nil members" do
      hash = described_class.new(status: 404).to_h
      expect(hash).to eq(title: "Not Found", status: 404)
    end

    it "omits type and forces title to the status phrase when type is unresolved (about:blank)" do
      problem = described_class.new(status: 404, title: "Custom Title")
      hash = problem.to_h(resolved_type: nil)
      expect(hash[:title]).to eq("Not Found")
      expect(hash).not_to have_key(:type)
    end

    it "emits the resolved type and keeps the explicit title" do
      problem = described_class.new(status: 404, type: :not_found, title: "Gone Missing")
      hash = problem.to_h(resolved_type: "https://api.example.com/problems/not_found")
      expect(hash[:type]).to eq("https://api.example.com/problems/not_found")
      expect(hash[:title]).to eq("Gone Missing")
    end

    it "falls back to i18n for the title when a slug is present" do
      I18n.backend.store_translations(:en, problem_details: { out_of_stock: { title: "Out of Stock" } })
      problem = described_class.new(status: 409, type: :out_of_stock)
      hash = problem.to_h(resolved_type: "https://example.com/problems/out_of_stock")
      expect(hash[:title]).to eq("Out of Stock")
    ensure
      I18n.backend.reload!
    end

    it "falls back to the status phrase when i18n has no title" do
      problem = described_class.new(status: 409, type: :unknown_slug)
      hash = problem.to_h(resolved_type: "https://example.com/problems/unknown_slug")
      expect(hash[:title]).to eq("Conflict")
    end

    it "includes detail, instance, and extensions" do
      problem = described_class.new(
        status: 422, type: :validation_failed, detail: "Name can't be blank",
        extensions: { errors: [{ pointer: "#/name", detail: "can't be blank" }] }
      )
      hash = problem.to_h(resolved_type: "/problems/validation_failed", instance: "/items")
      expect(hash[:detail]).to eq("Name can't be blank")
      expect(hash[:instance]).to eq("/items")
      expect(hash[:errors]).to eq([{ pointer: "#/name", detail: "can't be blank" }])
    end

    it "uses the passed (already-resolved) instance, falling back to the problem's own" do
      problem = described_class.new(status: 404, instance: "/items/42")
      expect(problem.to_h(instance: "/resolved")[:instance]).to eq("/resolved")
      expect(problem.to_h[:instance]).to eq("/items/42")
    end
  end

  describe ".pointer_for" do
    it "converts a flat attribute" do
      expect(described_class.pointer_for(:name)).to eq("#/name")
    end

    it "converts nested attributes with array indexes" do
      expect(described_class.pointer_for(:'items[0].name')).to eq("#/items/0/name")
    end

    it "maps :base to the whole document" do
      expect(described_class.pointer_for(:base)).to eq("#")
    end

    it "escapes RFC 6901 special characters" do
      expect(described_class.pointer_for(:'weird~key')).to eq("#/weird~0key")
    end
  end

  describe ".from_model" do
    let(:record) do
      double(
        errors: double(
          messages: { name: ["can't be blank", "is too short"], base: ["is invalid"] },
          full_messages: ["Name can't be blank", "Name is too short", "Is invalid"]
        )
      )
    end

    it "builds a 422 validation_failed problem with the errors extension" do
      problem = described_class.from_model(record)
      expect(problem.status).to eq(422)
      expect(problem.type).to eq(:validation_failed)
      expect(problem.detail).to eq("Name can't be blank")
      expect(problem.extensions[:errors]).to eq([
                                                  { pointer: "#/name", detail: "can't be blank" },
                                                  { pointer: "#/name", detail: "is too short" },
                                                  { pointer: "#", detail: "is invalid" }
                                                ])
    end

    it "accepts overrides" do
      problem = described_class.from_model(record, status: 400, type: :bad_input, detail: "Nope")
      expect(problem.status).to eq(400)
      expect(problem.type).to eq(:bad_input)
      expect(problem.detail).to eq("Nope")
    end
  end

  describe ".wrap" do
    it "passes a Problem through" do
      problem = described_class.new(status: 404)
      expect(described_class.wrap(problem)).to be(problem)
    end

    it "converts a Hash, sending unknown keys to extensions" do
      problem = described_class.wrap({ status: 429, detail: "Slow down", retry_in: 30 })
      expect(problem.status).to eq(429)
      expect(problem.detail).to eq("Slow down")
      expect(problem.extensions).to eq(retry_in: 30)
    end

    it "uses the fallback status when the Hash has none" do
      expect(described_class.wrap({ detail: "x" }, status: :forbidden).status).to eq(403)
    end

    it "defaults to 500 when no status is available at all" do
      expect(described_class.wrap({ detail: "x" }).status).to eq(500)
    end

    it "rejects other objects" do
      expect { described_class.wrap("oops") }.to raise_error(ArgumentError)
    end
  end
end
