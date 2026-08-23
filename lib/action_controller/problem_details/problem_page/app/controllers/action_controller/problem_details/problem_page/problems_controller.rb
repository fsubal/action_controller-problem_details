module ActionController
  module ProblemDetails
    module ProblemPage
      class ProblemsController < ::ActionController::Base
        SLUG_FORMAT = /\A[a-z0-9_-]+\z/.freeze
        MARKDOWN_LIBRARIES = ["commonmarker", "kramdown"].freeze

        layout false

        def index
          @slugs = document_slugs
        end

        def show
          @slug = params[:slug].to_s
          return head :not_found unless @slug.match?(SLUG_FORMAT)

          path = documents_path&.join("#{@slug}.md")
          return head :not_found unless path && File.file?(path)

          @source = File.read(path)
          @html = markdown_to_html(@source)
          @title = I18n.t("problem_details.#{@slug}.title", default: @slug.tr("_-", "  ").capitalize)
        end

        private

        def documents_path
          ActionController::ProblemDetails.configuration.documents_path
        end

        def document_slugs
          return [] unless documents_path && File.directory?(documents_path)

          Dir.glob("*.md", base: documents_path.to_s).map { |file| File.basename(file, ".md") }.sort
        end

        # Renders with commonmarker or kramdown when one of them is
        # available (neither is a runtime dependency); the view falls back
        # to the raw source in a <pre> when this returns nil.
        def markdown_to_html(source)
          MARKDOWN_LIBRARIES.each do |library|
            require library
            break
          rescue LoadError
            next
          end

          if defined?(::Commonmarker)
            ::Commonmarker.to_html(source)
          elsif defined?(::CommonMarker)
            ::CommonMarker.render_html(source)
          elsif defined?(::Kramdown)
            ::Kramdown::Document.new(source).to_html
          end
        end
      end
    end
  end
end
