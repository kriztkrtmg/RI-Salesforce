# ADR-006: Storage Strategy for Unmapped Submission Fields

- **Status:** **Superseded** by the 2026-05-27 reversal. The JSON-stash mechanism described below was implemented (`VRNA__Policy__c.Policy_Details_JSON__c`) and then removed: the field was deleted and the stash/unstash code paths were cut. `lifeInsured`, `workersComp`, `umbrella.underlyingPolicies[]`, `truckingOperations`, `mortgagee`, `generalLiability`, and `submittedBy` are now accepted on the wire but **not persisted**. If round-trip is needed for any of these blocks, the path forward is dedicated child SObjects (per ADR-011), not a re-introduced JSON column. Property sub-objects continue to map to `Property__c` columns per ADR-011. Also superseded in part by ADR-011 (D3 below was wrong — `Property__c` already has columns for the property sub-objects).
- **Date:** 2026-05-08 (amended after ADR-011 inventory; superseded 2026-05-27)
- **Scope:** Where to persist new submission DTO fields that have no obvious home on the existing Salesforce schema. After the inventory in ADR-011, this ADR's scope is narrowed to: `Beneficiary.ssn`, `Coverage.perDisablementLimit`, the `hazmtCertified` rename, and a small set of leftover blocks (umbrella underlying policies, GL additional insureds, WC class codes) where the JSON-stash strategy still applies
- **Deciders:** Renegade Engineering
- **Related:** ADR-005 (sequencing — Phase 2 blocker), **ADR-011 (supersedes the property/mortgagee mapping decision originally in §D1 — those go to `Property__c` columns, not JSON)**

## Context

The v2 spec adds DTO fields that the spec author included for completeness but for which the Renegade SF schema has no current target column. Three groups:

1. **Homeowners property sub-objects.** `basement` (`{present, type}`), `hvac` (`{airConditioning}`), `electrical` (`{updated, updateYear}`), `security` (`{burglarAlarm, doorLocks}`), `fireProtection` (`{distanceToHydrantFt, distanceToStationMiles}`), `exposures` (`{businessOnPremises, animals}`). The CAP schema treats these as first-class on a homeowners property; today they have no representation on `VRNA__Policy__c` or any related child object.
2. **`Beneficiary.ssn`.** Sensitive PII. The CAP itself flags it ("do not send over API; collect offline") but lists it as a field. We need to decide whether to accept it at all, and if yes, where it lands.
3. **`Coverage.perDisablementLimit`.** Roadside-assistance-specific limit. Sibling fields (`dailyLimit`, `maxDays`, `appliesTo`) presumably already map; this one does not.

Phase 2 (DTO additions) cannot ship without resolving where these go. Adding fields to a DTO that the ingest service then silently drops is worse than dropping them at the spec — it makes the contract a lie.

The constraints:

- **No greenfield SObjects for low-value data.** Creating a `Property_Detail__c` SObject for six rarely-used sub-blocks adds permission-set, sharing, and migration overhead disproportionate to the value.
- **No sensitive PII in unencrypted JSON blobs.** SSN cannot land in `Policy_Details_JSON__c` as plain text; it has to be either encrypted at rest or rejected.
- **Round-trip fidelity for GET.** Phase 6 (GET reshape) must replay every field that the POST accepted. A field accepted-then-dropped breaks audit/diff use cases the spec promises.

## Decision

### D1. **SUPERSEDED by ADR-011 §D3 for property and mortgagee.**

The original D1 said property sub-objects (basement, hvac, electrical, security, fireProtection, exposures) and mortgagee fields would be JSON-stashed on `VRNA__Policy__c.Policy_Details_JSON__c`. The schema inventory in ADR-011 found that **`Property__c` already has direct columns** for every one of those fields (`Basement__c`, `Basement_Type__c`, `Air_Conditioning_Type__c`, `Burglar_Protection_Device__c`, `Door_Locks__c`, `Distance_To_Fire_Hydrant__c`, `Distance_To_Fire_Station__c`, `Business_On_Premises__c`, `Animal_Exposure__c`, `Mortgagee_Full_Name__c`, etc.). Mapping to columns is correct; JSON-stash for these would be an anti-pattern.

This ADR's remaining D1 scope (for fields with no column home):

JSON-stashing on the existing `VRNA__Policy__c.Policy_Details_JSON__c` long-text field still applies to:

- `umbrella.underlyingPolicies[]` — array of `{ policyNumber, lineOfBusiness }`. Never queried individually.
- `generalLiability.additionalInsureds[]` — array of `{ name, address }`. Rarely queried.
- `workersComp.classificationCodes[]` — array of `{ code, payroll, rate, description }`. Tabular but rarely surfaced individually.
- `Coverage.perDisablementLimit` — keyed by the coverage's external id under a `coverages` key, **only if** the VRNA managed package blocks adding `perDisablementLimit__c` directly to `VRNA__Coverage__c`. Investigate at Phase 2; column is preferred.
- `mortgagee.loanNumber` and any `mortgagee.address.*` fields that turn out to have no `Property__c` column.

Schema-wise, the JSON envelope inside `Policy_Details_JSON__c` looks like:

```json
{
  "umbrella": { "underlyingPolicies": [ { "policyNumber": "CA-...", "lineOfBusiness": "commercial_auto" } ] },
  "generalLiability": { "additionalInsureds": [ { "name": "Denver Port Authority", "address": { ... } } ] },
  "workersComp": { "classificationCodes": [ { "code": "8232", "payroll": 1000000, "rate": 5.25 } ] },
  "coverages": { "cov-<id>": { "perDisablementLimit": 100 } }
}
```

Rationale: these blocks are read-rarely, write-once-per-submission, never queried individually. Promoting them to SObjects when nothing queries by them is YAGNI; promoting them to columns when they're inherently repeatable is a poor fit. JSON is the right shape for these specific structures.

### D2. Promote a JSON-stashed field the moment something queries it

JSON stash is a default, not a destination. Any time Apex needs to filter or report on one of these fields (e.g., "all homes with no smoke alarm"), we promote that specific field to a real custom column on the parent object and migrate. The JSON stash exists for round-trip fidelity, not for analytics.

### D3. Reject `Beneficiary.ssn` at the API boundary

The API accepts the field in the DTO (so the spec stays consistent) but the validator emits a `400 SSN_NOT_ACCEPTED` if the value is non-null. The DTO is never persisted to a column or to JSON.

Rationale: we don't have an encryption-at-rest story for this field today, the CAP itself instructs callers to collect SSN offline, and accepting-then-storing-unencrypted PII is a compliance liability. Rejecting at the boundary is honest. If a future ADR (probably an extension of ADR-002 on encryption) defines an encrypted SSN column on a Beneficiary object, this decision can be revisited.

### D4. `hazmtCertified` typo is treated as canonical

The CAP-aligned spelling is `hazmtCertified` (per the CAP schema). The Apex DTO renames `hazmatCertified` → `hazmtCertified` to match. We accept the typo as the contract because CAP is the upstream definition.

If/when CAP fixes the typo, we add a transitional acceptor (accept both, return only the corrected name) and deprecate the old name on a published timeline.

## Consequences

### Positive
- Phase 2 unblocks immediately. No schema migrations gating the DTO additions.
- Round-trip fidelity for GET (ADR-010) is achievable without new SObjects.
- SSN handling is conservative; we do not accumulate PII liability while the encryption story is incomplete.

### Negative
- The JSON stash is read-but-not-queryable. Reporting use cases on those fields require either promotion (D2) or downstream JSON parsing.
- A future need to query (e.g., "find policies with no burglar alarm for marketing") is a small migration — write a one-off batch to promote the field. Acceptable.
- The 400 on `ssn` will surprise integrators who assume the field is accepted because it is in the DTO. Mitigation: explicit `description` in the spec already calls out the rejection; release notes will reinforce.

### Neutral
- `Coverage_Details_JSON__c` is a new field on the coverages SObject. Trivial migration; one custom field, no record migration.

## Alternatives Considered

**New `Property_Detail__c` SObject for the six sub-blocks.** Rejected for ROI reasons (D1 rationale). Reconsider if any of the six fields becomes query-driven.

**Add six new custom-field groups directly on `VRNA__Policy__c`.** Rejected because `VRNA__Policy__c` is already wide and these fields are LOB-conditional (homeowners only). Putting LOB-specific fields on a polymorphic policy object trains future devs to keep doing the same — it is a worse pattern at scale than a JSON stash.

**Accept SSN and store encrypted via Salesforce Shield.** Rejected for now: Shield is licensed separately and the ROI for one optional field on one rarely-used coverage type is poor. Open to revisit when Shield is justified by other workloads.

**Drop SSN from the spec entirely.** Rejected: we want the spec to remain a faithful mirror of CAP so consumers can validate against either. Better to accept-and-reject with a clear error than to omit and surprise consumers with `unknown property`.

**Drop the property sub-objects from the spec.** Rejected: same reason — fidelity to CAP matters more than mapping completeness.

## Open Questions

- Should `Policy_Details_JSON__c` be schema-validated server-side against a JSON Schema document, or treated as opaque? Current default: opaque. Add validation only if we see corruption or schema drift in the wild.
- When Shield encryption arrives, does `Beneficiary.ssn` warrant its own ADR or fold into a broader PII-fields ADR? Likely the latter — there are other fields (driver license number, FEIN) that share the question.
