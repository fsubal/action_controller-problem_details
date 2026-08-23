# ActionController::ProblemDetails

RFC 9457 [Problem Details for HTTP APIs](https://www.rfc-editor.org/rfc/rfc9457.html) for Rails APIs.

Raise an error in a controller and get a standard `application/problem+json` response — with a `type` URI that resolves to real documentation, an i18n-aware `title`, and ActiveModel validation errors converted into the `errors` extension member.

```json
HTTP/1.1 422 Unprocessable Content
Content-Type: application/problem+json

{
  "type": "https://api.example.com/problems/validation_failed",
  "title": "Validation Failed",
  "status": 422,
  "detail": "Name can't be blank",
  "instance": "/items",
  "errors": [
    { "pointer": "#/name", "detail": "can't be blank" }
  ]
}
```

## Installation

```ruby
gem "action_controller-problem_details"
```

## Usage

### 1. Include the controller methods

Inclusion is explicit — the concern installs `rescue_from` handlers, so opting in is the contract. It works on `ActionController::Base` and `ActionController::API` alike.

```ruby
class ApplicationController < ActionController::API
  include ActionController::ProblemDetails::ControllerMethods
end
```

### 2. Raise errors

```ruby
class Api::V1::ItemsController < ApplicationController
  def create
    @item = Item.new(item_params)
    if @item.save
      render json: @item, status: :created
    else
      raise ActionController::ProblemDetails::Error.from_model(@item)
    end
  end
end
```

`Error.from_model` fills `detail` with `errors.full_messages.first` and adds the full set as the `errors` extension member, one entry per message, with an [RFC 6901 JSON Pointer](https://www.rfc-editor.org/rfc/rfc6901.html) per attribute (`#/name`; nested attributes become `#/items/0/name`; `:base` becomes `#`).

For anything else, construct the error directly. Unknown keywords become extension members:

```ruby
raise ActionController::ProblemDetails::Error.new(
  type: :out_of_stock,       # Symbol slug, String URI, or omitted
  status: 409,
  detail: "Only 2 left",
  balance: 2                 # extension member
)
```

Subclass it for domain errors and the type slug is derived from the class name (`Billing::OutOfStockError` → `:out_of_stock`):

```ruby
class OutOfStockError < ActionController::ProblemDetails::Error; end

raise OutOfStockError.new(status: 409, detail: "Only 2 left")
```

### 3. Or render directly

A `:problem` renderer is registered, so you can skip the exception entirely:

```ruby
render problem: { status: 429, detail: "Slow down", retry_in: 30 }
```

The response status always agrees with the `status` member, as RFC 9457 requires.

## Documenting your problem types

`type` should be a URI that documents the error. Mount the engine and write one Markdown file per type:

```ruby
# config/routes.rb
mount ActionController::ProblemDetails::ProblemPage::Engine, at: "/problems"
```

```
app/
  problems/
    validation_failed.md
    out_of_stock.md
```

`/problems` lists the documented types and `/problems/out_of_stock` renders that file. A `type: :out_of_stock` slug then resolves to an absolute `https://your-host/problems/out_of_stock`, built from the request at render time. Markdown is rendered when `commonmarker` or `kramdown` is available (neither is a dependency); otherwise the raw source is shown.

Slugs are restricted to `[a-z0-9_-]+`, and an undocumented slug returns 404.

If you host documentation elsewhere, skip the engine and set a base URL instead:

```ruby
config.type_url_base = "https://docs.example.com/problems"
```

With neither the engine mounted nor `type_url_base` set, a Symbol slug degrades to `about:blank` (the `type` member is omitted) and logs a warning once.

## Titles and i18n

`title` resolves in this order: an explicit `title:`, then `problem_details.<slug>.title` in your locale files, then the HTTP status phrase.

```yaml
# config/locales/problem_details.en.yml
en:
  problem_details:
    out_of_stock:
      title: "Out of Stock"
      detail: "This item is not currently available."  # optional default detail
```

The gem ships `en` and `ja` titles for its built-in slugs; your app's locale files override them.

## Built-in exception mappings

Common Rails exceptions are mapped out of the box:

| Exception | Status | Type slug |
|---|---|---|
| `ActiveRecord::RecordNotFound` | 404 | `not_found` |
| `ActiveRecord::RecordInvalid` | 422 | `validation_failed` (with `errors`) |
| `ActionController::ParameterMissing` | 400 | `parameter_missing` |

Each is resolved lazily by name, so the mappings are skipped when the gem in question isn't loaded. Add your own, or turn the defaults off:

```ruby
# config/initializers/problem_details.rb
ActionController::ProblemDetails.configure do |config|
  config.map_error "Pundit::NotAuthorizedError", type: :forbidden, status: 403

  # or with full control over the resulting problem
  config.map_error "MyGem::Throttled", type: :too_many_requests, status: 429 do |exception|
    ActionController::ProblemDetails::Problem.new(
      status: 429, type: :too_many_requests, detail: exception.message
    )
  end

  config.default_error_mappings = false
end
```

Mappings are read when `ControllerMethods` is included, so configure the gem in an initializer (which runs before controllers are autoloaded). Your mappings take precedence over the built-in ones, and the gem's own `Error` always wins over both.

## Configuration

```ruby
ActionController::ProblemDetails.configure do |config|
  config.default_instance = ->(request) { request.original_fullpath }  # default; nil to omit
  config.type_url_base    = nil                                        # default: derive from the request
  config.documents_path   = Rails.root.join("app/problems")            # default
  config.default_error_mappings = true                                 # default
end
```

## Use with action_controller-open_api

The gem exposes the JSON Schema for the envelope it produces:

```ruby
ActionController::ProblemDetails.json_schema
```

Paste it into an [action_controller-open_api](https://github.com/fsubal/action_controller-open_api) schema file's `$defs` and reference it from an error response:

```json
{
  "responses": {
    "4XX": {
      "description": "Problem Details",
      "content": {
        "application/json": {
          "schema": { "$ref": "#/$defs/ProblemDetails" }
        }
      }
    }
  },
  "$defs": {
    "ProblemDetails": { "...": "paste json_schema here" }
  }
}
```

It sits under `application/json` because that gem currently validates only that content type; teaching it `application/problem+json` natively is tracked on its side.

## Notes on RFC 9457

- Omitting `type` means `about:blank`, and the `title` is then forced to the HTTP status phrase, as the RFC advises.
- `type` URIs are emitted absolute, since consumers resolve relative references inconsistently.
- Extension members may not shadow `type`, `title`, `status`, `detail`, or `instance` — doing so raises `ArgumentError`.
- `detail` is meant for humans; put machine-readable data in extension members.
- `application/problem+json` is for error responses only; don't render it with a 2xx status.
- Pointers in `errors` reference the request document, which is approximate for form-encoded requests.
- Out of scope: `application/problem+xml`, multiple problems in one response, and advisory headers like `Retry-After` (set those yourself before raising).

## Development

```bash
bundle install
bundle exec rspec
bundle exec rubocop lib spec
```

A dummy Rails app lives at `test/dummy/`:

```bash
bundle exec rake dummy:server
```

## License

MIT.
