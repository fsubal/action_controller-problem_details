module ActionController
  module ProblemDetails
    # Resolves a Problem's type to the URI emitted in the JSON.
    #
    # - String types pass through verbatim.
    # - Symbol slugs become "#{type_url_base}/#{slug}" when
    #   config.type_url_base is set, otherwise
    #   "#{request.base_url}#{engine mount path}/#{slug}".
    # - When the engine isn't mounted (and no type_url_base is set), a
    #   Symbol slug degrades to nil (= about:blank) with a one-time warning.
    module TypeUrl
      class << self
        def resolve(problem, request)
          type = problem.type
          case type
          when nil then nil
          when String then type
          when Symbol then resolve_slug(type, request)
          else type.to_s
          end
        end

        # Memoized per process; call this when routes are reloaded (specs do).
        def reset!
          remove_instance_variable(:@mount_path) if defined?(@mount_path)
          @warned_unmounted = false
        end

        private

        def resolve_slug(slug, request)
          base = ProblemDetails.configuration.type_url_base
          return "#{base.to_s.chomp('/')}/#{slug}" if base

          path = mount_path
          if path.nil?
            warn_unmounted(slug)
            return nil
          end

          "#{request.base_url}#{path}/#{slug}"
        end

        def mount_path
          return @mount_path if defined?(@mount_path)

          @mount_path = discover_mount_path
        end

        def discover_mount_path
          return nil unless defined?(ProblemPage::Engine)
          return nil unless defined?(Rails) && Rails.respond_to?(:application) && Rails.application

          Rails.application.routes.routes.each do |route|
            next unless mounts_engine?(route.app)

            return route.path.spec.to_s.sub(/\(\.:format\)\z/, "").chomp("/")
          end
          nil
        end

        # A mounted engine sits behind wrappers (Mapper::Constraints, and
        # possibly more). Unwrap one layer at a time, checking each — note
        # that Engine.app is the engine's *internal* Rack app, so unwrapping
        # all the way down would step straight past the engine itself.
        def mounts_engine?(app)
          seen = 0
          while app && seen < 10
            return true if app == ProblemPage::Engine
            break unless app.respond_to?(:app)

            next_app = app.app
            break if next_app.equal?(app)

            app = next_app
            seen += 1
          end
          false
        end

        def warn_unmounted(slug)
          return if @warned_unmounted

          @warned_unmounted = true
          message = "[action_controller-problem_details] type slug :#{slug} was given but " \
                    "ProblemPage::Engine is not mounted and config.type_url_base is not set; " \
                    "the \"type\" member will be omitted (about:blank)."
          if defined?(Rails) && Rails.respond_to?(:logger) && Rails.logger
            Rails.logger.warn(message)
          else
            warn(message)
          end
        end
      end
    end
  end
end
