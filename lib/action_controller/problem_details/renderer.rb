# Registers the application/problem+json MIME type and the
# `render problem:` renderer. Required from the Railtie once
# ActionController has loaded.

unless Mime::Type.lookup_by_extension(:problem)
  Mime::Type.register "application/problem+json", :problem
end

ActionController::Renderers.add :problem do |object, options|
  problem = ActionController::ProblemDetails::Problem.wrap(object, status: options[:status])
  configuration = ActionController::ProblemDetails.configuration

  # RFC 9457: the "status" member must agree with the actual status line.
  # An explicit render(status:) option wins; otherwise the Problem decides.
  self.status = options[:status] ? Rack::Utils.status_code(options[:status]) : problem.status
  self.content_type = Mime[:problem]

  instance = problem.instance
  if instance.nil? && configuration.default_instance
    instance = configuration.default_instance.call(request)
  end

  JSON.generate(
    problem.to_h(
      resolved_type: ActionController::ProblemDetails::TypeUrl.resolve(problem, request),
      instance: instance
    )
  )
end
