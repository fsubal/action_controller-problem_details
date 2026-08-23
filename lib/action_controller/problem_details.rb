require "json"
require "pathname"
require "rack/utils"
require "active_support/concern"
require "active_support/core_ext/string/inflections"

require "action_controller/problem_details/version"
require "action_controller/problem_details/problem"
require "action_controller/problem_details/error"
require "action_controller/problem_details/error_mapping"
require "action_controller/problem_details/type_url"
require "action_controller/problem_details/controller_methods"
require "action_controller/problem_details/json_schema"
require "action_controller/problem_details/railtie" if defined?(Rails::Railtie)

module ActionController
  module ProblemDetails
    class Configuration
      # Proc called with the current request to fill the "instance" member
      # when the raised Problem doesn't carry one. Set to nil to omit "instance".
      attr_accessor :default_instance

      # Absolute base URL under which problem documents are hosted
      # (e.g. "https://api.example.com/problems"). When set, a Symbol type slug
      # resolves to "#{type_url_base}/#{slug}" without needing the engine.
      # When nil (default), the URL is built from request.base_url plus the
      # mount path of ProblemPage::Engine.
      attr_accessor :type_url_base

      # Whether the built-in exception mappings (ActiveRecord::RecordNotFound,
      # ActiveRecord::RecordInvalid, ActionController::ParameterMissing) are
      # registered by ControllerMethods. Defaults to true.
      attr_accessor :default_error_mappings

      attr_writer :documents_path

      def initialize
        @default_instance = ->(request) { request.original_fullpath }
        @type_url_base = nil
        @default_error_mappings = true
        @documents_path = nil
        @custom_error_mappings = []
      end

      # Directory holding the per-error-type Markdown documents served by
      # ProblemPage::Engine. Defaults to Rails.root/app/problems.
      def documents_path
        return Pathname.new(@documents_path) if @documents_path

        Rails.root.join("app", "problems") if defined?(Rails) && Rails.root
      end

      def map_error(class_name, type:, status:, detail: nil, &block)
        @custom_error_mappings << ErrorMapping.new(class_name, type: type, status: status, detail: detail, &block)
      end

      # Built-in mappings first, then user-registered ones. ControllerMethods
      # registers them in this order, so with rescue_from's reverse-order
      # lookup, user mappings take precedence over the built-in ones.
      def error_mappings
        (default_error_mappings ? ErrorMapping.defaults : []) + @custom_error_mappings
      end
    end

    class << self
      def configuration
        @configuration ||= Configuration.new
      end

      def configure
        yield(configuration)
      end
    end
  end
end
