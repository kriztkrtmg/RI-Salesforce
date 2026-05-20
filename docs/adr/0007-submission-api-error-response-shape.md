# ADR-007: Submission API Error Response Shape

- **Status:** Proposed
- **Date:** 2026-05-08
- **Scope:** The structure and content of 4xx error responses from `RI_SubmissionRestApi` and the related v2 endpoints, especially for conditional and field-level validation failures introduced in the v2 spec
- **Deciders:** Renegade Engineering
- **Related:** ADR-005 (sequencing — Phase 3), ADR-006 (storage — D3 references this ADR for SSN rejection)

## Context

The v2 spec's `ApiResponse` envelope already defines an `errors[]` array with `code`, `message`, and `fields[]` on each entry. Today the implementation populates this only loosely:

- `RI_SubmissionRestApi` (line 49) emits `'submissionId path parameter is required'` as a flat `message`, with no `code` and no `fields[]`.
- `RI_SubmissionApiValidator` (existing) returns a single concatenated message string for the first failure it encounters and stops. Multiple errors in the same payload are not surfaced.
- Conditional validation (e.g., `business` required when `account.type = commercial`, `vehicle.insuredValue` required when `ownershipType` is `financed|leased`) is largely not enforced; where it is, the message is a hand-rolled string with no structured field path.

Phase 3 of the rollout (per ADR-005) is the right time to fix this because the validator is being touched anyway to add the new required-field and enum checks. Fixing the error shape opportunistically avoids a follow-up pass.

The constraints driving this ADR:

- **Field paths must be machine-parseable.** Integrators will surface validation errors in their own UIs; "expected vehicle to have insuredValue" as a string is harder to render than `fields: ["policies[1].vehicles[0].insuredValue"]`.
- **Multiple errors per response.** Stopping at the first failure is hostile to integrators who would otherwise iterate fix-fail-fix-fail-fix-fail. Collect all violations and return them in one shot.
- **Codes must be stable.** `message` strings are for humans and may be tweaked over time; `code` is the machine-readable contract and must not churn.
- **Backward compatibility.** Existing callers parse `message` only. Adding `code` and `fields[]` does not break them; tightening or rewording `message` might.

## Decision

### D1. Structured error entries

Every 4xx body uses the `ApiResponse` envelope with one or more `errors[]` entries. Each entry has:

```json
{
  "code": "MISSING_REQUIRED_FIELD",
  "message": "policies[1].vehicles[0].insuredValue is required when ownershipType is financed",
  "fields": ["policies[1].vehicles[0].insuredValue"]
}
```

`code` is a stable SCREAMING_SNAKE_CASE identifier. `message` is human-readable and may evolve. `fields[]` is an array of JSON Pointer-ish dotted paths (using `[i]` for arrays) into the request body.

### D2. Closed catalog of error codes

A new Apex enum-like class `RI_SubmissionErrorCode` defines the canonical code strings. Initial set:

| Code | When |
|---|---|
| `MISSING_REQUIRED_FIELD` | A field marked `required` in the schema is absent or null. |
| `MISSING_CONDITIONAL_FIELD` | A field that is conditionally required is absent (e.g., `vehicle.insuredValue` when financed). |
| `INVALID_ENUM_VALUE` | A value is supplied but not in the documented enum. |
| `MISSING_LOB_BLOCK` | An LOB-specific block is absent (e.g., `property` for homeowners). |
| `INCONSISTENT_FIELDS` | Two fields are mutually-bound and disagree (e.g., `mortgagee` present without `paymentMethod=mortgagee_pay`). |
| `DUPLICATE_IN_REQUEST` | Same-envelope duplicate detected (e.g., two vehicles with same VIN). See ADR-009. |
| `SSN_NOT_ACCEPTED` | A non-null `ssn` was supplied. See ADR-006 §D3. |
| `INVALID_FORMAT` | A value violates a documented format (e.g., VIN length, date string). |
| `UNKNOWN_FIELD` | A field is present in the body that is not in the documented schema. (Soft-fail: log + warn, do not 400 — see D5.) |

Adding a new code is a code change, not a runtime config. The enum is the source of truth; spec docs and tests reference its constants.

### D3. Collect-all-then-fail

The validator builds an `errors[]` list by walking the entire envelope, then returns 400 with the full list — never short-circuits. The cost of walking the rest of the tree on a known-bad payload is negligible compared to the integrator UX improvement.

The single exception is hard structural failures (e.g., body is not valid JSON, top-level `policies` is missing entirely). Those return immediately with one error because further walking would crash.

### D4. JSON-pointer-ish paths

`fields[]` entries use the form `policies[1].vehicles[0].insuredValue` (dot for object members, `[i]` for arrays, 0-indexed). Not strict RFC 6901 JSON Pointer because dots-and-brackets are easier to grep in log messages and copy into integrator tickets.

A field error with `fields: []` (empty array) means "no specific field — the error is about the envelope as a whole" (e.g., `INCONSISTENT_FIELDS` that spans two paths uses `fields: ["policies[0].mortgagee", "policies[0].billing.paymentMethod"]` with both paths listed).

### D5. Unknown fields are warned, not rejected

Strict-mode rejection of unknown fields breaks every integrator the moment the spec adds a field they have not heard of yet. We instead:

- Log the unknown field at WARN with the request id.
- Return a `WARN`-level entry on the response (a new `warnings[]` array sibling to `errors[]` — additive, non-breaking).
- Continue processing.

This preserves forward-compatibility — integrators can ship at the spec version they last reviewed without breaking when the spec adds a field.

### D6. HTTP status mapping

| Status | When |
|---|---|
| `400` | Validation failure (any of the codes in D2). Body has `errors[]` populated. |
| `404` | Path-id resolution failure (no envelope, no policy, etc.). Body may have a single error with code `NOT_FOUND`. |
| `409` | External-id conflict where idempotent reuse is impossible (rare; mostly a CRUD-mirror concern). Code `DUPLICATE_EXTERNAL_ID`. |
| `500` | Server fault (uncaught exception, integration timeout). `code` is `INTERNAL_ERROR`; do not leak stack traces in `message`. |

## Consequences

### Positive
- Integrators can render structured validation in their UIs without parsing strings.
- Multi-error responses cut iteration cost on initial integration significantly.
- The error code catalog gives us a stable contract while leaving message wording free to evolve.
- Unknown-field tolerance (D5) means spec additions never break existing integrators.

### Negative
- The validator becomes more complex — it must accumulate errors and continue walking. Adding a new conditional rule means writing the rule, the code, and the test for the path-format string. Modest tax.
- Existing log-scraping or alerts that grep for specific message strings will need to migrate to grepping on `code`. Easy fix; document in release notes.
- `warnings[]` is a new field on the response envelope. Strict-decoder integrators (rare) may need to opt into ignoring it; OpenAPI spec marks it `additionalProperties: true` to avoid that issue.

### Neutral
- The error code catalog is a soft contract: removing a code is a breaking change, adding one is not. Same rules as enum values in any public API.

## Alternatives Considered

**Stop at first failure.** Cheaper to implement, but actively user-hostile. Rejected.

**Return validation errors as a single concatenated message string.** Status quo. Preserves backward compat but makes integrator UX bad. Rejected because Phase 3 is the right time to break this pattern.

**Use strict RFC 6901 JSON Pointer paths.** More standards-compliant but harder to read in logs. Rejected on ergonomics; standards compliance has no caller value here.

**Reject unknown fields strictly.** Spec-purist position, but breaks rolling upgrades. Rejected per D5.

**Map every conditional rule to its own code (e.g., `VEHICLE_FINANCED_NEEDS_INSURED_VALUE`).** Code explosion. Rejected — `MISSING_CONDITIONAL_FIELD` plus a clear `message` and `fields[]` is enough. Codes are about classes of failure, not specific rule instances.

## Open Questions

- Do we provide an error catalog page in `docs/openapi/` listing every code with example payloads? Probably yes, but not blocking for Phase 3 — can land alongside Phase 4 docs.
- Should `warnings[]` be returned on 200 success too, not just 4xx? Lean yes — useful for "you sent an unknown field" on a successful request — but this is a Phase 3 decision the validator owners can make.
