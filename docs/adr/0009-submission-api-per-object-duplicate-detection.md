# ADR-009: Per-Object Duplicate Detection on Submission Ingest

- **Status:** Proposed
- **Date:** 2026-05-08
- **Scope:** How the Submission API ingest path detects and handles duplicate objects (account, business, contact, policy, driver, vehicle, coverage, location, mortgagee, beneficiary) when a caller re-posts overlapping data, with or without external ids
- **Deciders:** Renegade Engineering
- **Related:** ADR-005 (sequencing — Phase 5 is the highest-risk phase), ADR-007 (errors), ADR-008 (id generation, where matcher returns existing id), ADR-010 (GET reshape consumes the duplicate summary), **ADR-011 (defines the `Submission__c` SObject that hosts the duplicate audit log; supersedes earlier drafts of D7 that referenced `Quote_Request__c`)**

## Context

The v2 spec (under POST `/api/v2/submissions` description) commits the server to per-object duplicate detection: every object inside the envelope is matched against existing records by external id first, then by a natural key, and reused-or-updated rather than always inserted. This is the largest single behavioral change in the v2 rollout.

Today the implementation is much weaker:

- **Account** is upserted by `Legacy_AccountId__c` only (`RI_SubmissionIngestService.upsertAccount`, line 117). No natural-key fallback.
- **Contacts** are split into "has external id → upsert" and "no external id → insert" (lines 250–254). A contact submitted twice without an id will produce two contact rows.
- **Policies, drivers, vehicles, coverages, locations** have no dedupe — every ingest creates fresh child rows, which is why the existing tests rely on the caller supplying stable external ids.
- **Same-envelope duplicates** are not checked at all. Two vehicles in the same payload with the same VIN result in two vehicle rows, which is a data-integrity bug, not a feature.

The spec's match-key table is:

| Object       | Primary key             | Fallback natural key                                  |
|--------------|-------------------------|-------------------------------------------------------|
| `account`    | `accountId`             | `email` + `phone`, then `firstName + lastName + dob`  |
| `business`   | `account.accountId`     | `fein`, then `legalName + primaryAddress.postalCode`  |
| `contacts[]` | `contactId`             | `email`, then `firstName + lastName + dateOfBirth`    |
| `policies[]` | `policyId`              | `carrier.code` + `policyNumber` (when both present)   |
| `drivers[]`  | `driverId`              | `licenseNumber` + `licenseState`                      |
| `vehicles[]` | `vehicleId`             | `vin`                                                 |
| `coverages[]`| `coverageId`            | `type` + `coverageCode` (within parent policy)        |
| `locations[]`| `locationId`            | `address.street + postalCode` (within parent policy)  |
| `mortgagee`  | n/a                     | `name` + `address.postalCode`                         |
| `beneficiaries[]` | n/a                | `firstName + lastName + relationship`                 |

The constraints we are designing against:

- **Governor limits.** Naively running one SOQL per object per request is a fast path to `Too many SOQL queries`. We need batched lookups.
- **Latency.** Adding 7+ SOQL hops to the synchronous portion of the ingest is unacceptable; partners rely on fast 200/206 responses.
- **Correctness over speed.** Wrong matches (e.g., merging two distinct accounts that happen to share an email+phone tuple) are worse than slow ingest. Match keys must be conservative.
- **Auditability.** Every matched-vs-created decision must be visible to the caller (the `duplicates` summary in the response) and must be queryable later for incident response.

## Decision

### D1. Two-pass matcher: external-id first, natural key second

For each object class, the matcher executes in a fixed order:

1. **External-id pass.** If the caller supplied an external id, look up by it. If found, use that record; we are done. If not found, the caller's id is honored on insert.
2. **Natural-key pass.** Only runs if no external id was supplied (or supplied id missed). Performs the natural-key SOQL per the spec table. Multiple keys per object are tried in priority order; the first match wins.
3. **Create.** If neither pass produces a match, generate a new external id (per ADR-008) and insert.

The order is non-negotiable: external id wins because it is the caller's explicit assertion of identity. Natural-key match is the fallback for callers who can't or don't supply an id.

### D2. Single matcher class, batched SOQL per object class

A new `RI_SubmissionDuplicateDetector` class:

```apex
public class RI_SubmissionDuplicateDetector {
    public DuplicateSummary detect(RI_SubmissionDTO submission);
}
```

Internally it does **one SOQL per object class per envelope**, not one per object. For example, all vehicles in the envelope get matched in a single query keyed on the VIN list:

```apex
SELECT Id, Legacy_VehicleId__c, VIN__c
FROM Vehicle__c
WHERE VIN__c IN :allVinsInEnvelope
```

Then in-Apex bucketing pairs each envelope vehicle with its match (or no-match). Two SOQL passes per object class — one for the external-id lookup, one for the natural-key lookup — in the worst case where every object goes through both. Total SOQL budget: ~12 queries for a fully-populated submission, well within governor limits.

### D3. Same-envelope duplicates fail-fast with `400 DUPLICATE_IN_REQUEST`

Before any database lookup, the matcher walks the envelope and detects in-request duplicates by the same natural-key tuple. Two vehicles with the same VIN, two drivers with the same license-number+state, two contacts with the same email — all return `400 DUPLICATE_IN_REQUEST` with the conflicting paths in `errors[].fields[]` (per ADR-007).

Rationale: same-envelope duplicates are unambiguously bad data. Silently merging would lose the caller's intent ("I sent two vehicles, where did the second one go?"), and inserting both would create exactly the duplicate this ADR exists to prevent.

### D4. Match scope is parent-bounded for child collections

Coverages, drivers, vehicles, locations are looked up **within the parent policy**, not globally. Two policies legitimately may have a coverage of `type: bodily_injury_liability` each; that is not a duplicate. The matcher SOQL includes the parent policy id in the WHERE clause for every child collection.

Mortgagee and beneficiary are similarly policy-scoped.

Account-level natural-key matching is global within the SF org. Contact matching is account-scoped (a contact's email is unique-within-account, not globally — the same person may legitimately appear under two unrelated accounts).

### D5. Update-in-place merge semantics: non-null fields overwrite, nulls do not

When the matcher returns a match, the ingest service merges the incoming DTO into the existing record:

- A non-null field in the request **overwrites** the corresponding column.
- A null or omitted field in the request **leaves the existing column unchanged**.

This means a partial re-submission can update specific fields without erasing data, while a complete re-submission acts as a full refresh. It also means `null` in the request is never a "delete" — that requires a DELETE call on the resource.

Concretely: if a vehicle exists with `color: silver, annualMileage: 12000`, and a re-submission supplies `{vin: ..., color: blue}`, the result is `color: blue, annualMileage: 12000`.

### D6. Conflict resolution when external id and natural key disagree

If the caller supplies `vehicleId: veh-abc-123` AND a vehicle with that id exists AND a *different* vehicle with a matching VIN exists, the response is `400 EXTERNAL_ID_NATURAL_KEY_CONFLICT` with both record references in `fields[]`.

Rationale: silently picking one is wrong (we cannot know which the caller meant). Asking is the correct move.

### D7. Match audit log

Every match decision is captured on **`Submission__c.Duplicate_Summary_JSON__c`** (long-text field on the new envelope SObject defined in ADR-011 — earlier drafts placed this on `Quote_Request__c`, which was wrong). This serves as:

- The source for the `duplicates` block in POST and GET responses.
- An audit trail for "why did my second submission not create a new vehicle?" support questions.
- A debugging surface — running an integration test can dump this field to verify the matcher behaved as expected.

The field is written synchronously by the ingest service after all matches are resolved and before any DML.

### D8. Feature flag for production rollout

A new `RI_Submission_Settings__c.DedupeEnabled__c` org-level boolean gates the matcher. Default `true` after Phase 5 ships, but the flag exists so we can disable dedupe without revert if it misbehaves under production load. The flag is per-org, not per-tenant; we are not running a partial rollout.

## Consequences

### Positive
- The contract documented in the spec becomes real. Partners can re-submit safely.
- The `duplicates` audit trail (D7) is queryable and supports debugging weeks after the fact.
- Same-envelope duplicate detection (D3) catches caller bugs at the boundary, not silently.
- Update-in-place semantics (D5) make partial re-submissions a useful tool, not a bug.

### Negative
- Adds 6–12 SOQL queries to a hot synchronous path. Measured impact must be benchmarked before Phase 5 ships; mitigation is the matcher's batch-per-class design (D2).
- The matcher is the largest single code change in the v2 rollout; reviewing it carefully matters.
- Ambiguous matches (D6) become the integrator's problem to fix. Acceptable — silent merging would be worse — but it does require a clearer error message than current 400s.

### Neutral
- The match-key table in the spec is the source of truth. If we discover a poorly-chosen key in production (e.g., contact-email match producing too many false positives), we revise the spec and adjust the matcher; we don't quietly diverge.

## Alternatives Considered

**External-id-only matching (status quo).** Forces every caller to maintain stable ids. Friction-heavy for first-time integrators and doesn't catch in-request duplicates. Rejected — this is precisely what the spec change exists to fix.

**Natural-key-first matching, external id only as a tiebreaker.** Inverts D1. Rejected because the caller's explicit external id is a stronger signal of intent than any natural key the server can guess.

**No same-envelope dedupe — silently merge.** Rejected per D3 rationale. Loss of caller intent.

**Per-object SOQL (one query per object, not per object class).** Hits governor limits on large envelopes. Rejected per D2.

**Synchronous matcher in-line, vs. async matcher in a queueable.** The matcher must run synchronously because the `duplicates` summary is part of the POST response, and because the policy-queueable downstream needs to know which policy id to write against. Async would force a multi-call pattern that is not in the spec. Rejected.

**Promote the duplicate audit log to a first-class SObject (`Submission_Match_Decision__c`) with one row per object match.** Cleaner queryability than a JSON blob. Rejected for now: the volume of rows would be large (one envelope can produce 20+ match decisions), and the JSON-on-`Submission__c` shape is sufficient for current support and audit needs. Reconsider if we need analytics over match patterns.

## Open Questions

- What is the right match-key for `business` when neither `fein` nor `legalName + postalCode` is supplied? Probably "no fallback — accept as a fresh business under the matched account" but worth confirming with whoever owns the commercial account model.
- Beneficiary matching by `firstName + lastName + relationship` is weak (two children in the same family policy can share names). Consider tightening to include date-of-birth when supplied, or accept that beneficiary dedupe is best-effort. Recommended: include `dateOfBirth` when present, fall back to the listed key when not.
- Does the matcher need to honor `with sharing` on the SOQL? Default yes — same as every other selector in the codebase. The integration user running ingest already has the right object permissions to see existing records.
- Should `Legacy_VehicleId__c` and similar fields become **unique** at the schema level so a duplicate insert raises a DML error as a backstop? Lean yes; cheap insurance, no impact on the matcher logic.
