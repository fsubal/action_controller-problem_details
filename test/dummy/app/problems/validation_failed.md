# Validation Failed

The submitted representation did not pass validation.

## What to do

Inspect the `errors` extension member. Each entry has:

- `pointer` — a JSON Pointer (RFC 6901) into the request document
- `detail` — the human-readable message for that field

Fix the offending fields and retry the request.
