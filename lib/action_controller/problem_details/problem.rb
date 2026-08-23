module ActionController
  module ProblemDetails
    # Immutable value object for one RFC 9457 problem detail.
    #
    # `type` accepts a String (used verbatim as the type URI), a Symbol
    # (a slug resolved to the ProblemPage engine's URL at render time),
    # or nil (the member is omitted, which consumers must read as
    # "about:blank" per RFC 9457 section 3.1.1).
    class Problem
      RESERVED_MEMBERS = [:type, :title, :status, :detail, :instance].freeze

      attr_reader :status, :type, :title, :detail, :instance, :extensions

      def initialize(status:, type: nil, title: nil, detail: nil, instance: nil, extensions: {})
        @status = Rack::Utils.status_code(status)
        raise ArgumentError, "unknown status: #{status.inspect}" if @status.zero?

        @type = type
        @title = title
        @detail = detail
        @instance = instance
        @extensions = normalize_extensions(extensions)
        freeze
      end

      def self.from_model(record, status: 422, type: :validation_failed,
                          title: nil, detail: nil, instance: nil, extensions: {})
        errors = record.errors.messages.flat_map do |attribute, messages|
          messages.map { |message| { pointer: pointer_for(attribute), detail: message } }
        end

        new(
          status: status,
          type: type,
          title: title,
          detail: detail || record.errors.full_messages.first,
          instance: instance,
          extensions: { errors: errors }.merge(extensions)
        )
      end

      # RFC 6901 JSON Pointer (in "#" URI fragment form) for a Rails
      # attribute name. Nested attributes use dots and array indexes
      # ("items[0].name" => "#/items/0/name"); :base points at the
      # whole document ("#").
      def self.pointer_for(attribute)
        name = attribute.to_s
        return "#" if name == "base"

        segments = name.gsub(/\[(\d+)\]/, '.\1').split(".")
        escaped = segments.map { |segment| segment.gsub("~", "~0").gsub("/", "~1") }
        "#/#{escaped.join('/')}"
      end

      # Coerces the argument of `render problem:` into a Problem.
      # Hash keys other than the reserved members become extensions.
      def self.wrap(object, status: nil)
        case object
        when Problem
          object
        when Hash
          hash = object.transform_keys(&:to_sym)
          extensions = hash.reject { |key, _| RESERVED_MEMBERS.include?(key) }
          new(
            status: hash[:status] || status || 500,
            type: hash[:type],
            title: hash[:title],
            detail: hash[:detail],
            instance: hash[:instance],
            extensions: extensions
          )
        else
          raise ArgumentError, "render problem: expects a #{name} or a Hash, got #{object.class}"
        end
      end

      def type_slug
        @type if @type.is_a?(Symbol)
      end

      def status_phrase
        Rack::Utils::HTTP_STATUS_CODES[@status]
      end

      # Serializes to a Hash ready for JSON encoding. nil members are
      # omitted. When the type could not be resolved to a URI, the "type"
      # member is omitted entirely (= about:blank) and RFC 9457's advice
      # that the title then be the HTTP status phrase is enforced.
      def to_h(resolved_type: nil, instance: nil)
        hash = {}

        if resolved_type
          hash[:type] = resolved_type
          hash[:title] = @title || i18n_lookup("title") || status_phrase
        else
          hash[:title] = status_phrase
        end

        hash[:status] = @status

        detail = @detail || (resolved_type ? i18n_lookup("detail") : nil)
        hash[:detail] = detail if detail

        instance ||= @instance
        hash[:instance] = instance if instance

        hash.merge(@extensions)
      end

      private

      def normalize_extensions(extensions)
        normalized = extensions.transform_keys(&:to_sym)
        reserved = normalized.keys & RESERVED_MEMBERS
        if reserved.any?
          raise ArgumentError, "extension members #{reserved.inspect} would shadow reserved RFC 9457 members"
        end

        normalized.freeze
      end

      def i18n_lookup(member)
        slug = type_slug
        return nil unless slug
        return nil unless defined?(I18n)

        I18n.t("problem_details.#{slug}.#{member}", default: nil)
      end
    end
  end
end
