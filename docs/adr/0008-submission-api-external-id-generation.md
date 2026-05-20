# ADR-008: External-ID Generation for Submission Ingest

- **Status:** Proposed
- **Date:** 2026-05-08
- **Scope:** Behavior of the Submission API when the caller omits `accountId`, `contactId`, `policyId`, `driverId`, `vehicleId`, `coverageId`, or `locationId` on a POST submission. Specifically: whether the server generates one, what format it uses, and how the generated id is communicated back.
- **Deciders:** Renegade Engineering
- **Related:** ADR-005 (sequencing — Phase 4), ADR-009 (dedupe — generation interacts with matching)

## Context

The v1 implementation required callers to supply `legacyAccountId`, `legacyContactId`, etc. on every submission. The v2 spec relaxes this — those fields are now optional. The rationale in the spec doc:

> Optional client-supplied external id. Omit on first submission to let the server generate one (returned in the response). Supplying an existing accountId upserts the matching account.

Two motivations:

1. **First-time submitters.** A partner integrating for the first time has no Renegade-side ids yet. Forcing them to mint their own ids (or to pre-call a "create account, get id" endpoint) before they can post a submission is friction.
2. **Light-touch integrations.** Some callers (e.g., a quick agency-portal form) have no system of record on their side that could even produce a stable id. They want to fire-and-forget a submission and have the server tell them what it created.

The design questions:

- **What format should the server use?** UUID? Salesforce 18-char id (no — that's the SF Id, intentionally not exposed)? A Renegade-prefixed scheme (`RNG-ACCT-...`)? Random?
- **When does the server generate?** Always when null? Only when null AND no natural-key match? (Interacts with ADR-009.)
- **How does the caller learn the generated id?** Response body shape, single id, or per-object summary?
- **Collision risk.** External ids must be unique across the relevant SObject. We need a generation scheme with vanishingly small collision probability AND a deterministic fallback if a collision somehow happens.
- **Idempotent replay.** A second POST with the same `submissionId` returns the cached result (per existing idempotency rules). The cached result must contain the originally-generated ids, not new ones.

## Decision

### D1. UUIDv4 with a Renegade prefix

Generated ids use the format `<prefix>-<uuidv4>`. Prefixes are per-object:

| Object | Prefix | Example |
|---|---|---|
| account | `acct` | `acct-5f9e6a7c-3d2b-4e1a-9c8b-12f7d6a4e3b1` |
| contact | `ctc` | `ctc-…` |
| policy | `pol` | `pol-…` |
| driver | `drv` | `drv-…` |
| vehicle | `veh` | `veh-…` |
| coverage | `cov` | `cov-…` |
| location | `loc` | `loc-…` |

Rationale:

- UUIDv4 collision probability is negligible at our scale (we will not generate enough ids for a birthday-paradox concern in any realistic horizon).
- The prefix makes ids self-describing in logs and integrator emails. `acct-…` is unambiguous; a bare UUID is not.
- The prefix is short enough to stay under SF external-id length limits (`Legacy_AccountId__c` is a `Text(40)`; `acct-` + 36-char UUID = 41 chars — see D2 for the fix).
- The prefix is **lowercase** to match the spec's camelCase field names; consistency with surrounding JSON.

### D2. UUID without dashes when length matters

External-id columns on SF custom fields are typed as `Text(40)`. The chosen format is:

```
<prefix>-<uuid-without-dashes>
```

i.e., `acct-5f9e6a7c3d2b4e1a9c8b12f7d6a4e3b1` — 33 characters (4 + 1 + 32 minus the four UUID dashes), comfortably under 40.

Apex generation:

```apex
private static String generate(String prefix) {
    Blob b = Crypto.generateAesKey(128);  // 16 random bytes
    String hex = EncodingUtil.convertToHex(b);  // 32 hex chars
    return prefix + '-' + hex;
}
```

This is the same primitive `RI_SubmissionIngestService.generateSubmissionId()` already uses, just with a typed prefix.

### D3. Generate when omitted, after dedupe match check

The order on each object is:

1. If the caller supplied an external id: use it. (Subsequent ingest will upsert — see ADR-009.)
2. If the caller did not supply an external id but the natural-key matcher (per ADR-009) finds an existing record: reuse the existing record's external id.
3. If neither: generate a new id and create a fresh record.

This means callers who omit ids on a re-submission will not have a duplicate created — the matcher catches them. Callers who supply ids retain full control and idempotency.

### D4. Generated ids returned in the duplicate summary

The POST response's `SubmissionAcceptedResult.duplicates` (per ADR-009) carries `outcome: created` and the generated id for each object. There is no separate `generatedIds` block — it would duplicate information already in `duplicates`.

For idempotent replay (a second POST with the same `submissionId`), the cached `duplicates` block — including any server-generated ids from the first run — is replayed verbatim. Generation never happens twice for the same logical object.

### D5. Generated ids are stable forever

Once generated and persisted on `Legacy_AccountId__c` (etc.), the id never changes. The server does not expose any "regenerate id" path. If a caller wants to switch to their own id scheme, they must do so by deleting and recreating, not by mutating the external id on an existing record.

### D6. The path resource (`/api/v2/accounts/{accountId}`) accepts both client-supplied and server-generated ids transparently

There is no syntactic distinction between the two in URLs or in path validation. The server treats `Legacy_AccountId__c` as opaque. A handful of stricter format checks (e.g., must be non-empty, must be ≤40 chars) are enforced at the boundary; otherwise any string is accepted on input. The prefix-and-uuid format is a server-side default for *generated* ids only — it is not enforced on caller-supplied ids.

## Consequences

### Positive
- First-time submitters can integrate without a "create account" pre-call.
- Generated ids are self-describing in logs and tickets.
- The same primitive that generates `submissionId` today is reused — minimal new code.
- Round-trip read (Phase 6 GET) returns the generated id alongside the rest of the envelope, so the caller learns the id once and never has to ask again.

### Negative
- Two id schemes coexist in the wild — caller-supplied (often the partner's internal id, schema-free) and server-generated (`acct-<uuid>`). Code that grep-filters ids by prefix needs to handle both, but no Apex actually does this today.
- Generated ids are opaque to humans. A support engineer reading a log for `acct-5f9e…` cannot map it to a partner without joining against the SF Account record. Acceptable — same problem exists for any UUID-based system.

### Neutral
- The prefix-and-uuid format adds one Apex helper (~10 lines) and one constants class. No infrastructure change.

## Alternatives Considered

**Use raw UUIDv4 (no prefix).** Cleaner format, but loses the self-describing property in logs. Rejected on ergonomics.

**Use a sequential counter (`acct-1`, `acct-2`, …).** Predictable and short, but requires a custom-setting-based counter with locking semantics or an Apex managed package. UUIDs avoid all of that. Rejected on complexity.

**Use the Salesforce 18-char Id directly.** Spec explicitly forbids exposing SF Ids in API bodies (see top-of-spec conventions). Rejected.

**Use a hash of the natural key (e.g., `acct-<sha256(email+phone)>`).** Tempting because the same input always produces the same id, which is a kind of free dedupe. Rejected because (a) it leaks PII into the id, (b) any change to the natural key formula migrates every id forever, and (c) ADR-009 already handles natural-key matching at the lookup layer where it belongs.

**Generate only when no natural-key match exists, never when caller-supplied id is present even if it does not match anything.** Already what D3 says, just stated negatively. Match.

**Server-generate even when caller supplied an id (treat caller id as a hint).** Rejected — callers supply ids precisely because they want their own scheme. Overriding it would surprise integrators and break their dedupe on their side.

## Open Questions

- Should we publish the prefix-and-uuid format in the spec's `description` so partners can recognize server-generated ids? Lean yes — non-binding documentation, but useful. Add to `docs/openapi/submission-api.yaml` description field for each id field.
- If a future tenant has an existing partner-side id format that conflicts with our `acct-<uuid>` scheme (e.g., they also use `acct-` prefix), do we care? No — external ids are unique within Renegade's namespace. Their internal collisions are their problem.
