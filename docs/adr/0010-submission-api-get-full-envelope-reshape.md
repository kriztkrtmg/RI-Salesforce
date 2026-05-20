# ADR-010: GET Submission Full-Envelope Reshape

- **Status:** Proposed
- **Date:** 2026-05-08
- **Scope:** How `GET /api/v2/submissions/{submissionId}` reconstructs and returns the full submission envelope as it was ingested, in the same shape as the POST request body, plus ingest metadata and per-policy outcomes
- **Deciders:** Renegade Engineering
- **Related:** ADR-005 (sequencing — Phase 6, last), ADR-008 (id generation — generated ids must be visible on read), ADR-009 (dedupe — the `duplicates` block on the response comes from here), **ADR-011 (defines `Submission__c` as the host record for the canonical envelope cache; supersedes earlier drafts that placed cache fields on `Quote_Request__c`)**

## Context

Today, `RI_SubmissionRestApi.handleGet` (`force-app/main/submissionApi/classes/RI_SubmissionRestApi.cls`, lines 42–92) returns a slim status payload — `submissionId`, `envelopeId`, `accountId`, `ingestStatus`, callback metadata, and a flat policies array with status/error per policy. It does not replay the originally-ingested envelope. Callers who want to know "what did I send and what happened to each piece of it" cannot get that from one call; they have to walk the CRUD-mirror endpoints (`/accounts/{id}`, `/policies/{id}`, etc.) and reconstruct it themselves.

The v2 spec promises a much richer GET response (`SubmissionDetail`) that:

- Replays `account`, `business`, `contacts[]`, `policies[]` in the exact shape of the POST body.
- Adds `ingestStatus`, `envelopeId`, `accountId`, `createdAt`, `updatedAt`.
- Adds `policyOutcomes[]` parallel to `policies[]` with status/error per policy.
- Adds the `duplicates` block from ADR-009 so the audit trail survives later reads.

The implementation question is: where does this data come from on the read side?

Two reasonable strategies exist, with very different tradeoffs:

**A. Reconstruct from the SF graph.** On every GET, query Account → Contacts → Policies → (drivers, vehicles, coverages, locations, property, lifeInsured, beneficiaries, workersComp, umbrella, generalLiability, truckingOperations, mortgagee) and project them back into the submission DTO shape.

**B. Cache the original payload.** Store the full POST body on `Submission__c` at ingest time; replay it on GET, augmented with current ingest status and outcomes.

The constraints:

- **Round-trip fidelity.** A field accepted on POST must come back on GET. Strategy A loses fidelity for any field stashed in JSON (per ADR-006) unless the read side knows to dig it back out.
- **Drift.** Strategy B replays the original payload — so if a downstream process updates the underlying records (e.g., a CSR fixes a typo on the policy), the GET still shows the old data. Strategy A reflects current state.
- **Cost.** Strategy A runs ~10 SOQL queries per GET; Strategy B runs 1. At low volume both are acceptable; at scale, A burns governor budget.
- **Schema evolution.** Strategy B's cached payload is in whatever DTO shape was current at write time. If we change the DTO later, old envelopes return old shapes. Strategy A always returns the current shape because it projects from current data.

Neither strategy is universally better. The decision below is a hybrid.

## Decision

### D1. Cache the canonicalized request payload at ingest

At ingest time, after validation but before any DML, the ingest service writes the **canonicalized** submission DTO (post-validation, with server-generated ids filled in, in current DTO shape) to **`Submission__c.Canonical_Envelope_JSON__c`** (long-text field on the new envelope SObject defined in ADR-011 — earlier drafts placed this on `Quote_Request__c`, which was wrong).

The canonical form is **distinct** from the raw caller bytes also cached on `Submission__c.Raw_Payload_JSON__c`. We keep both:

- `Submission__c.Raw_Payload_JSON__c` — the original caller body for forensic/audit purposes (exactly what the caller sent, including fields the validator stripped).
- `Submission__c.Canonical_Envelope_JSON__c` — the GET-replay source (what the server actually accepted, with server-generated ids inlined).

Storing only the raw form would force the GET path to re-run the validator and id-generator on every read, which is incorrect — the cached generated ids must not change between calls.

"Canonicalized" means:

- Server-generated external ids are baked in (the cached form does not contain "id was null").
- Trim/normalization the validator applied is preserved.
- Fields the validator rejected are not present (the cached form represents what was actually accepted, not what was sent).

Rationale: the cached form is a faithful record of "what we accepted as the submission." It is the source of truth for the audit-trail use case the spec promises.

### D2. Strategy B is the default — replay the cached envelope

`GET /api/v2/submissions/{submissionId}` deserializes `Submission__c.Canonical_Envelope_JSON__c` into the response, augments it with current ingest metadata (`ingestStatus`, `updatedAt` from the `Submission__c` record) and per-policy outcomes (from `Submission__c.Policy_Outcomes_JSON__c`), and returns it.

This means:

- The response always shows the submission as it was originally accepted, plus current processing status.
- Round-trip fidelity is preserved for free, including JSON-stashed fields from ADR-006.
- The read path runs ~2 SOQL queries: one for the envelope, one for per-policy outcomes.

### D3. Strategy A is available via `?refresh=true`

A query parameter `?refresh=true` switches to Strategy A — reconstruct from the SF graph at GET time. Use cases:

- A CSR has updated the underlying policy/contact/vehicle records since ingest, and the partner wants the current state.
- The spec evolves and the cached payload is in an older shape; `?refresh=true` returns the current-shape projection.

When `?refresh=true` is used, the response includes a `dataSource: refreshed` field at the top of `SubmissionDetail` (default is `dataSource: cached`). This is observable, not silent.

### D4. New `RI_SubmissionDetailDTO` mirrors the spec exactly

A new Apex DTO class `RI_SubmissionDetailDTO` is the response type. It composes the existing submission DTOs (`RI_SubmissionDTO.Account`, `Contact`, etc.) with the new metadata and outcome fields. It is **distinct** from `RI_SubmissionDTO` (the request DTO) so the response shape can evolve independently.

Existing read DTOs (`RI_PolicyReadDTO`, `RI_ContactReadDTO`, `RI_AccountReadDTO`) are used by the CRUD-mirror endpoints (`GET /accounts/{id}`, etc.) and are slim by design. They are **not** suitable for the submission GET — that endpoint needs the full envelope shape. The submission GET uses the request-side DTOs (or a thin wrapper around them) so the request and response shapes match exactly.

### D5. `Canonical_Envelope_JSON__c` is the source of truth for replay

If the field is empty or unparseable for a given submission, the GET returns 200 with `dataSource: refreshed` and a warning entry: the response is reconstructed from the SF graph because the cache was unavailable. This is the graceful-degradation path; it should never fire in steady state but covers historical envelopes ingested before this field existed.

A backfill is **not** required. Submissions ingested before Phase 6 ships will hit the warning path on GET. Acceptable — the cache populates organically as new submissions come in, and most callers query recent submissions only. As a fallback inside the warning path, the read service may opportunistically deserialize `Submission__c.Raw_Payload_JSON__c` (the raw caller bytes) and project that into the response shape — the fidelity is identical for envelopes that did not receive server-generated ids, and partial otherwise.

### D6. Idempotent-replay POST returns the cached `SubmissionDetail` shape

When a caller POSTs with a `submissionId` that has already completed, the response body today returns `SubmissionAcceptedResult` with `cached: true`. We extend this: the cached replay also includes the full `SubmissionDetail` payload (as `data.detail`, additive — does not break existing clients). Callers who want one-call "submit-or-fetch" semantics get the full envelope on a replay without a second GET.

This is a minor convenience that costs essentially nothing once D1 is in place; the cached payload already exists.

### D7. Sensitive fields in the cached payload

Per ADR-006 §D3, `Beneficiary.ssn` is rejected at the boundary and never persisted. The cached payload accordingly never contains an SSN. If future fields require encryption-at-rest, the cache must encrypt them or omit them — to be addressed in the ADR that introduces such fields, not here.

## Consequences

### Positive
- Single SOQL on the hot read path (D2) — well within governor limits at any reasonable volume.
- Round-trip fidelity is automatic: the cache *is* the envelope.
- JSON-stashed fields (ADR-006) round-trip correctly without read-side knowledge of where they were stashed.
- The `?refresh=true` escape hatch (D3) covers the legitimate "current state, please" use case without making it the default.
- The `duplicates` block from ADR-009 is part of the cached payload; no separate reconstruction needed on GET.

### Negative
- Duplicates a chunk of data that *also* lives in the projected SF graph. Storage-wise this is small (a long-text column per envelope), but it is data duplication and the two can drift if the SF graph is updated outside the API. Mitigation: the spec is explicit that the submission GET shows the *as-ingested* state; the CRUD-mirror endpoints show current state. Different endpoints, different semantics.
- `?refresh=true` is a more complex code path than the cached read. We carry the projection logic anyway as a fallback (D5).
- Schema evolution of the DTOs creates a tail of old-shaped cached envelopes. We must be able to deserialize old shapes for as long as the spec supports them. Mitigation: tolerant deserialization (extra fields ignored, missing fields default), and a documented deprecation policy for spec changes that are not backward-compatible at the cache level.

### Neutral
- `Ingested_Envelope_JSON__c` is a long-text column. Salesforce long-text limits (131,072 chars) accommodate any realistic submission. Outsized envelopes (huge fleets) may need a follow-up ADR if we hit the limit; not anticipated.

## Alternatives Considered

**Strategy A only (always reconstruct from the SF graph).** Rejected for round-trip fidelity reasons (JSON-stashed fields are hard to reconstruct without read-side knowledge of every storage location) and SOQL cost.

**Strategy B only (no `?refresh=true`).** Tempting for simplicity. Rejected because the "current state" use case is real and forcing callers to hit 8+ CRUD endpoints to assemble it themselves is bad UX.

**Cache only the hash of the envelope and re-fetch on read.** Pointless — the storage savings of hashing-only are negligible at submission scale and the read cost is the same as Strategy A.

**Use platform cache (`Cache.Org`) for the envelope.** Org cache is volatile and size-limited; the envelope must survive indefinitely for audit. Rejected.

**Make the `?refresh=true` semantics the default and cache nothing.** Rejected per Strategy A reasoning.

**Drop `?refresh=true` from this ADR; add later if needed.** Tempting (YAGNI argument), but the `dataSource` field needs to exist in the response from day one or adding `?refresh=true` later becomes a breaking change. Cheaper to design it in upfront.

## Open Questions

- Should `Ingested_Envelope_JSON__c` be field-history-tracked? Lean no — the field is write-once at ingest and never updated; history tracking adds noise. If we ever support post-ingest amendment, revisit.
- Do we need a TTL on the cache (e.g., evict after 90 days)? Lean no — submissions are persistent records and the cache is part of the audit trail. Storage is cheap.
- Should `?refresh=true` be a separate operation (`getSubmissionRefreshed`) for cleaner OpenAPI tooling? Lean no — same logical resource, query-parameter variant is the standard idiom.
