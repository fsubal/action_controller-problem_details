module ActionController
  module ProblemDetails
    JSON_SCHEMA_PATH = File.expand_path("schema/problem_details.json", __dir__)

    # The canonical JSON Schema for the problem+json envelope this gem
    # produces (including the "errors" extension member). Returns a fresh
    # Hash each call so callers can mutate or merge it freely — e.g. paste
    # it into the $defs of an action_controller-open_api schema file.
    def self.json_schema
      JSON.parse(File.read(JSON_SCHEMA_PATH))
    end
  end
end
