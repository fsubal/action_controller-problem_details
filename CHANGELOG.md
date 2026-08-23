# Changelog

## [Unreleased]

### Added

- `ActionController::ProblemDetails::Problem`, an immutable value object for one RFC 9457 problem detail, with `.from_model` converting ActiveModel validation errors into the `errors` extension member (JSON Pointer per attribute).
- `ActionController::ProblemDetails::Error`, raised from controllers; subclasses derive their type slug from the class name.
- `ControllerMethods`, installing `rescue_from` handlers for the gem's `Error` plus a configurable exception mapping registry (built-in mappings for `ActiveRecord::RecordNotFound`, `ActiveRecord::RecordInvalid`, and `ActionController::ParameterMissing`).
- `application/problem+json` MIME type and a `render problem:` renderer.
- i18n titles via `problem_details.<slug>.title`, with `en` and `ja` defaults for built-in slugs.
- `ProblemPage::Engine`, a mountable engine serving per-type Markdown documentation, to which Symbol type slugs resolve as absolute URIs.
- `ActionController::ProblemDetails.json_schema`, the envelope schema for use with action_controller-open_api.
