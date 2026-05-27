# ADR-005: Submission API v2 Implementation Sequencing

- **Status:** **Partially superseded** (2026-05-27). The schema-asks table referenced `VRNA__Policy__c.Policy_Details_JSON__c` and `VRNA__Policy__c.Submission_Id__c` as Phase 2 deliverables — both columns were deleted from `VRNA__Policy__c` (no schema gain on Policy, JSON-stash semantics reversed). Phases otherwise stand.
- **Date:** 2026-05-08
- **Scope:** The order in which we land the runtime changes that bring `RI_SubmissionRestApi` and friends in line with the v2 OpenAPI spec at `docs/openapi/submission-api.yaml`
- **Deciders:** Renegade Engineering
- **Related:** ADR-006 (storage strategy), ADR-007 (error shape), ADR-008 (external-id generation), ADR-009 (duplicate detection), ADR-010 (GET reshape)

## Context

The OpenAPI spec for the Submission API was rewritten in this branch (`feature/external-api-integration`) to match the partner-facing CAP schema. The spec changes are large in aggregate but partition cleanly into six phases of runtime work. The Apex implementation under `force-app/main/submissionApi/` has not been touched yet — every phase is still a divergence between contract and behavior.

Shipping all six phases as a single PR would be high-risk:

- Several phases change response shape or HTTP status codes (external-id generation, dedupe summary, GET reshape) and downstream consumers depend on the current shape.
- The validator tightening will produce new 400s for payloads that succeed today; the blast radius is unclear until we run it against real traffic.
- The duplicate-detection phase touches every write path in the ingest service and is the highest-risk single change in the set.
- The property sub-objects, beneficiary `ssn`, and `Coverage.perDisablementLimit` raise SF schema questions (new custom fields vs. JSON stash) that should not block field renames or callback removal.

We need a sequencing strategy that:

1. Lands low-risk, reversible changes first so the team builds confidence with the new spec.
2. Defers shape-breaking changes until the easy wins are out of the way.
3. Isolates the high-risk duplicate-detection work to a single PR with its own test plan.
4. Lets us pause between phases — each phase must leave the system in a deployable state.

## Decision

We land the work in six phases, each its own PR, in this order:

| Phase | Theme | Risk | Why this position |
|---|---|---|---|
| **1** | Field renames (`legacy*Id` → `*Id`) + callback feature removal + create `Submission__c` SObject and migrate ingest-write path off `Quote_Request__c` | Low–Medium | Refactor + deletion + new SObject creation. Phase 1 grew in scope after ADR-011 corrected the envelope-object decision. Still mostly mechanical; the new SObject's fields are well-defined and the ingest service's writes are the only call sites. |
| **2** | DTO additions (property sub-objects, `ssn`, `perDisablementLimit`, `hazmtCertified` rename, `Premium.currency` required) | Low–Medium | Additive at the DTO level. Forces the storage decision (ADR-006) before validators care. |
| **3** | Validator tightening + structured error responses | Medium | Introduces new 400s. Easier to diagnose against a clean DTO shape (post-Phase 2) than against a moving target. |
| **4** | External-id generation when omitted | Medium | Changes response shape (new fields). Done after validators so the new fields land with proper validation. |
| **5** | Per-object duplicate detection + duplicate summary | High | Touches every write path. Done after IDs are stable so the matcher has clean keys. |
| **6** | GET `/api/v2/submissions/{submissionId}` full-envelope reshape | Medium | Read-side change. Done last because it must serialize state that all earlier phases are still mutating. |

Each PR is independently shippable and reversible. None of the earlier phases assume a later phase is in place.

## Rationale

### Why renames first
Phase 1 is the cheapest change with the highest test coverage payoff. If anything in the deploy pipeline, prettier config, or test harness has rotted on this branch, we discover it during a refactor rather than during a behavioral change. It also unblocks every later phase from carrying both old and new field names in DTOs.

### Why validators before ID generation
ID generation changes the response — new fields appear that didn't before. If we ship that before validators are tight, we get reports of "missing required field" errors mixed with "the response shape changed" reports, and root-causing becomes harder. Tightening validators first surfaces the shape errors against the *current* response, then ID generation arrives in a known-good shape.

### Why dedupe before GET reshape
The reshape must serialize the full envelope as it was ingested, including which objects were created vs. reused (the `duplicates` block on `SubmissionDetail`). If we land the GET reshape before dedupe, we have to write throwaway code that fakes the duplicates summary, then rewrite it. Doing dedupe first lets the GET reshape consume real data.

### Why no "big bang"
The spec already lives in this branch and partner integrators may start coding against it. We want the runtime to converge on the spec one observable behavior at a time, not in a single 2,000-line PR that rewrites half of `RI_SubmissionIngestService` simultaneously. Each phase changes one thing and is small enough to review.

## Consequences

### Positive
- Each phase is a small reviewable PR with a focused test plan.
- We get observable progress against the spec on a weekly cadence rather than all-at-once.
- High-risk work (Phase 5) is isolated and can be reverted without dragging Phases 1–4 with it.
- Downstream consumers see the spec converge gradually — they can adopt new field names (Phase 1) before they have to handle new validation errors (Phase 3).

### Negative
- During the transition, the documented spec is ahead of the implementation. We must communicate which phases have shipped vs. proposed in release notes.
- Test data fixtures (`RI_SubmissionApi_TestData.cls`) get touched in nearly every phase. Coordination cost is real.
- A consumer who reads the spec and tries the API mid-transition may get behavior that looks broken (e.g., dedupe documented but not yet running). Mitigation: a short "implementation status" section in `docs/openapi/README.md` that we update as phases land.

### Neutral
- Some refactors (e.g., extracting `RI_SubmissionDuplicateDetector`) only happen in Phase 5; Phases 2–4 still call the existing inline upsert logic. That's fine — the refactor lands when it's needed.

## Alternatives Considered

**Big-bang single PR.** Rejected: too large to review, too risky to roll back, and forces every consumer to absorb every change at once.

**Spec-first vs. impl-first ordering reversed.** I.e., implement Phase 1, then update *just* the Phase 1 portion of the spec, etc. Rejected: we already have a complete spec in the branch, and partial-spec churn is more confusing than spec-ahead-of-impl. Spec drift is easier to communicate via release notes than spec rewrites are to track in PRs.

**Skip Phase 1 and bundle it into Phase 2.** Rejected: Phase 1 is the deploy-pipeline canary. Bundling it removes that signal.

**Move dedupe earlier (Phase 3 or 4).** Rejected: dedupe needs stable external ids and tight validators upstream of it. Moving it earlier means writing dedupe code that has to work with two ID schemes and lax inputs, doubling its complexity for no gain.

## Open Questions

- Does each phase need its own feature flag, or is per-PR rollout sufficient? Default position: per-PR rollout, but Phase 5 (dedupe) may warrant a `RI_SubmissionDedupeEnabled__c` org-level toggle so we can disable it without revert if it misbehaves under load.
- Do we hold the spec back to match impl, or keep it ahead? Current decision: keep spec ahead, document phase status in `docs/openapi/README.md`.

## Schema Asks Summary

The full v2 rollout requires the following Salesforce schema additions. Per ADR-011 (which supersedes earlier guidance in 005/006/009/010 about reusing `Quote_Request__c`), the work introduces **two new SObjects** plus targeted custom fields on existing objects. The previous version of this summary was wrong; this is the authoritative list.

### New SObjects

| SObject | Purpose | ADR | Phase |
|---|---|---|---|
| `Submission__c` | The ingest envelope. Parent of policies created from one POST. Holds raw payload, canonical envelope, dedupe summary, per-policy outcomes, ingest status, source/agent/channel metadata. | 011 | 1 |
| `Beneficiary__c` | Life-policy beneficiaries. Lookup to `VRNA__Policy__c`. | 011 | 2 |
| `Submission_Location__c` | BOP / commercial-property locations. Lookup to `VRNA__Policy__c` (and optional lookup to `Submission__c`). Named with `Submission_` prefix to avoid collision with Salesforce's reserved `Location` namespace. | 011 | 2 |

### New custom fields on existing SObjects

| Field | Object | Type | ADR | Phase |
|---|---|---|---|---|
| `Submission__c` | `VRNA__Policy__c` | Lookup(`Submission__c`) | 011 | 1 |
| Per-LOB column additions (life insured fields, GL/trucking flat fields if package permits) | `VRNA__Policy__c` | various | 011 | 2 |
| Property mortgagee address fields, electrical-update fields if missing | `Property__c` | various | 011 | 2 |
| `Failure_Reason__c` (if missing) | `Proposed_Carrier__c` | Text Area | 011 | 2 |

### New custom setting

| Asset | Type | Purpose | ADR | Phase |
|---|---|---|---|---|
| `RI_Submission_Settings__c.DedupeEnabled__c` | List Custom Setting, one boolean | Dedupe feature flag | 009 | 5 |

### Existing fields reused (no schema change)

| Field | Object | Reused for |
|---|---|---|
| `Property__c.Basement__c`, `Basement_Type__c`, `Air_Conditioning_Type__c`, `Burglar_Protection_Device__c`, `Door_Locks__c`, `Distance_To_Fire_Hydrant__c`, `Distance_To_Fire_Station__c`, `Business_On_Premises__c`, `Animal_Exposure__c`, `Mortgagee_*__c` | `Property__c` | Property sub-objects (basement/hvac/security/fireProtection/exposures) and mortgagee — all map to direct columns; **no JSON stash for these** (correction to ADR-006). |
| `VRNA__Policy__c.Policy_Details_JSON__c` | `VRNA__Policy__c` | Reduced footprint: only umbrella underlying policies, GL additional insureds, WC class codes, and (if the package blocks columns) `Coverage.perDisablementLimit`. |
| `VRNA__Policy__c.Submission_Id__c` | `VRNA__Policy__c` | Stays as a denormalized text grouper alongside the new `Submission__c` lookup. |
| `Driver__c.Legacy_DriverId__c`, `Vehicle__c.Legacy_VehicleId__c`, `Property__c.*`, `Contact.Legacy_ContactId__c`, `Account.Legacy_AccountId__c` | various | Existing external-id columns — no rename in the SF schema; only the API field names change (`legacyXxxId` → `xxxId`). |

### Fields to delete (Phase 1, callback removal)

`Callback_Url__c`, `Callback_Headers_JSON__c`, `Callback_Secret__c`, `Callback_Status__c`, `Callback_Deliveries_JSON__c` — currently on `Quote_Request__c` (will not be migrated to `Submission__c`).
