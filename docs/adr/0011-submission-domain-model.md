# ADR-011: Submission Domain Model

- **Status:** **Partially superseded** (2026-05-27 / 2026-05-28). Three rounds of reversal:
  1. The `VRNA__Policy__c.Policy_Details_JSON__c` JSON-sidecar approach (proposed throughout this ADR for `umbrella.underlyingPolicies[]`, `generalLiability.additionalInsureds[]`, `workersComp.classificationCodes[]`, `Coverage.perDisablementLimit`) was implemented and then **reversed**: the column was deleted and the stash/unstash code was cut. `VRNA__Policy__c.Submission_Id__c` (the text grouper) was deleted — the Policy→Submission linkage is severed; reverse linkage survives via `Submission__c.Policy_Outcomes_JSON__c`. The `Submission__c` lookup on Policy (D2) was never implemented.
  2. The three child `Legacy_*Id__c` external-id columns proposed in D3/D4 (`RI_Coverage__c.Legacy_CoverageId__c`, `RI_Location__c.Legacy_LocationId__c`, `RI_Beneficiary__c.Legacy_BeneficiaryId__c`) were removed — caller-supplied child IDs are now silently discarded, the CAP queueable plain-inserts these children, and `RI_PolicyPatchService` uses atomic delete-then-insert replace semantics for coverages instead of upsert-by-external-id.
  3. The dedicated LOB-block sub-trees on policy (`generalLiability`, `workersComp`, `umbrella`, `truckingOperations`, `lifeInsured`, top-level `mortgagee`) and `policies[].quotedCarriers[]` were retired from the wire schema. Their fields were merged into the existing entities: GL operational data + trucking operational data + `priorLosses5yr` → `business`; GL co-insureds → `policies[].additionalInsureds[]`; WC class codes → `policies[].classificationCodes[]`; life insured demographics → `contacts[]` with `role: "primary_insured"`; mortgagee → `policies[].property.mortgagee` (nested). `quotedCarriers[]` was dropped — CAP intake does not carry carrier-quote data; downstream quoting workflows continue to populate `Proposed_Carrier__c` via other code paths.

  The rest of the domain model (`Submission__c` envelope, `RI_Coverage__c`/`RI_Location__c`/`RI_Beneficiary__c` child objects themselves, ADR-009 dedupe placement) stands.
- **Date:** 2026-05-08
- **Scope:** The Salesforce object that represents a submission ingest envelope, the lookups that link it to existing domain objects (Account, Contact, Policy, Driver, Vehicle, Property, Coverage), and the small set of new child objects required for LOB-specific blocks that have no existing home
- **Deciders:** Renegade Engineering
- **Supersedes parts of:** ADR-005 (schema-asks summary), ADR-006 (property storage strategy — was wrong), ADR-009 (dedupe summary location), ADR-010 (envelope cache location)
- **Related:** ADR-008 (external-id generation), ADR-009 (dedupe), ADR-010 (GET reshape)

## Context

Earlier ADRs (005/006/009/010) leaned on `Quote_Request__c` as the home for submission-envelope state — caching the canonical envelope, the duplicate summary, and the per-policy outcomes there. That conflation is wrong: `Quote_Request__c` is the **rating-and-quoting** workflow object, not the submission ingest envelope. Reusing it would force a single SObject to model two distinct concepts (an envelope of policies vs. a rating attempt against carriers) and would add submission-only fields to a record that has its own lifecycle.

A second mistake: ADR-006 proposed JSON-stashing property sub-objects (basement, hvac, electrical, security, fire protection, exposures) on `VRNA__Policy__c.Policy_Details_JSON__c`. Inspection of the schema shows `Property__c` already has **direct columns** for every one of those sub-objects (`Basement__c`, `Air_Conditioning_Type__c`, `Burglar_Protection_Device__c`, `Door_Locks__c`, `Distance_To_Fire_Hydrant__c`, `Distance_To_Fire_Station__c`, `Business_On_Premises__c`, `Animal_Exposure__c`), as well as `Mortgagee_Full_Name__c`, `Mortgagee_Loan_Amount__c`, etc. The mapping target exists; we should write to columns, not stash.

A third correction: `VRNA__Policy__c` already has a `Submission_Id__c` text field with description *"Top-level submission envelope id (from the Submission API POST). Groups policies created from the same submission."* This is the existing hint that a Submission entity is supposed to exist as a first-class SObject — the field has been waiting for its parent to be created.

Object-inventory findings driving this ADR:

| Submission DTO entity | Existing SObject | Status |
|---|---|---|
| `account` (incl. business) | `Account` | Standard. `Legacy_AccountId__c` exists. |
| `contacts[]` | `Contact` | Standard. `Legacy_ContactId__c` exists. |
| `policies[]` | `VRNA__Policy__c` | Managed. `Legacy_PolicyId__c` exists. `Submission_Id__c` exists as a text grouper. |
| `coverages[]` | `RI_Coverage__c` | Renegade-owned, fully extensible. Already has `Legacy_CoverageId__c`, all limit/deductible fields, and a master-detail `Policy__c` lookup to `VRNA__Policy__c`. (`VRNA__Coverage__c` is a separate managed-package object that we do not use for submission ingest.) |
| `drivers[]` | `Driver__c` | Custom. `Legacy_DriverId__c`, `Legacy_AccountId__c` already present. |
| `vehicles[]` | `Vehicle__c` | Custom. `Legacy_VehicleId__c`, `Legacy_AccountId__c`, `Legacy_Primary_DriverId__c` already present. |
| `property` (homeowners) | `Property__c` | Custom. Has direct columns for every sub-object the spec defines, plus mortgagee fields. |
| `mortgagee` | `Property__c.Mortgagee_*__c` fields | No separate object — fields live on `Property__c`. |
| `quotedCarriers[]` | `Proposed_Carrier__c` | Already linked to `Policy__c` and to `Quote_Request__c`. Fits the carrier-quote shape. |
| `lifeInsured` | none | No object; would need new object or fields on Policy. |
| `beneficiaries[]` | none | No object today. |
| `locations[]` (BOP, CP) | `RI_Location__c` | Already exists under `force-app/main/submissionApi/objects/`. Has `Legacy_LocationId__c`, 18 fields (address, building ownership, year built, sq ft, construction type, occupancy type, building/BPP limits, sprinkler, alarm, etc.), and master-detail `Policy__c` lookup to `VRNA__Policy__c`. |
| `workersComp.classificationCodes[]` | none | No object today. |
| `umbrella.underlyingPolicies[]` | none | No object today. |
| `generalLiability.additionalInsureds[]` | none | No object today. |
| `truckingOperations` | none | No object today; flat block of regulatory fields. |

The asks:

1. Stop reusing `Quote_Request__c` for submission state.
2. Map property sub-objects (and mortgagee) to existing `Property__c` columns, not to JSON.
3. Decide for each missing entity whether to create a new SObject, add columns to `VRNA__Policy__c`, or stash in JSON.

## Decision

### D1. Create `Submission__c` as the envelope SObject

A new custom SObject `Submission__c` represents one POST `/api/v2/submissions` envelope. It is the parent record for the entire ingest tree.

Fields:

| Field | Type | Purpose |
|---|---|---|
| `Name` | Auto Number, `SUB-{00000000}` | Display name |
| `Submission_External_Id__c` | Text(64), External Id, **Unique** | The API's `submissionId` (idempotency key) |
| `Account__c` | Lookup(`Account`) | The account this submission resolves to (set after account match/create in the ingest pipeline) |
| `Primary_Contact__c` | Lookup(`Contact`) | The contact marked `isPrimary: true` in the envelope |
| `Source__c` | Picklist (`agency_height`, `partner`, `api`) | `submission.source` |
| `Channel__c` | Picklist (`web`, `mobile`, `api`, `partner`) | `submission.channel` |
| `Agent_Code__c` | Text(64) | `submission.agentCode` |
| `Submitted_At__c` | DateTime | `submission.submittedAt`; defaults to receive time |
| `Remarks__c` | Long Text(2000) | `submission.remarks` |
| `Ingest_Status__c` | Picklist (`processing`, `partial`, `completed`, `failed`) | Aggregate status across all policies |
| `Raw_Payload_JSON__c` | Long Text(131072) | The raw caller body (forensic / audit) |
| `Canonical_Envelope_JSON__c` | Long Text(131072) | Post-validation canonicalized envelope with server-generated ids inlined (replay source for GET — ADR-010) |
| `Duplicate_Summary_JSON__c` | Long Text(32768) | Per-object created-vs-reused summary (ADR-009) |
| `Policy_Outcomes_JSON__c` | Long Text(32768) | Per-policy outcomes (parallel to `policies[]` by index) |
| `Cached_Replay_At__c` | DateTime | Timestamp of last idempotent-replay hit |
| `API_Version__c` | Text(16) | The contract version this envelope was ingested under (e.g., `v2.0.0`) |

Standard `CreatedBy`, `CreatedDate`, `LastModifiedDate` carry the rest of what the GET response needs.

**Sharing model:** Private; integration user accesses via the existing Submission API permission set. Not exposed in the Lightning UI for now (read-only Setup-page lookup is enough for support).

### D2. Add `Submission__c` Lookup on `VRNA__Policy__c`

A new lookup field `VRNA__Policy__c.Submission__c` (Lookup, not master-detail) points to the parent submission. The existing `VRNA__Policy__c.Submission_Id__c` text field stays — it is denormalized for quick text search and survives if the Submission record is ever deleted — but the lookup becomes the authoritative relationship.

Lookup, not master-detail, because a `VRNA__Policy__c` has its own lifecycle (renewals, endorsements) that outlives the submission that created it. Cascade-delete on submission removal is wrong here.

### D3. Map property sub-objects to existing `Property__c` columns

The DTO blocks `property.basement`, `property.hvac`, `property.electrical`, `property.security`, `property.fireProtection`, `property.exposures`, and `mortgagee` map to existing columns on `Property__c`:

| DTO path | `Property__c` column |
|---|---|
| `property.basement.present` | `Basement__c` (boolean/picklist — confirm in mapping) |
| `property.basement.type` | `Basement_Type__c` |
| `property.hvac.airConditioning` | `Air_Conditioning_Type__c` |
| `property.security.burglarAlarm` | `Burglar_Protection_Device__c` (mapped) |
| `property.security.doorLocks` | `Door_Locks__c` |
| `property.fireProtection.distanceToHydrantFt` | `Distance_To_Fire_Hydrant__c` |
| `property.fireProtection.distanceToStationMiles` | `Distance_To_Fire_Station__c` |
| `property.exposures.businessOnPremises` | `Business_On_Premises__c` |
| `property.exposures.animals` | `Animal_Exposure__c` |
| `property.electrical.updated` | (none today — see D7 below) |
| `mortgagee.name` | `Mortgagee_Full_Name__c` |
| `mortgagee.loanNumber` | (no obvious column; consider new field or JSON) |
| `mortgagee.address.*` | (no obvious columns — likely needs new fields or shared with Property address) |

This **supersedes ADR-006 §D1**. The JSON-stash strategy applies only to fields with no column home (see D7 for the list of leftovers).

### D4. New child SObjects — only where the entity is queryable and non-trivial

After the schema inventory in §Context (which discovered `RI_Coverage__c` and `RI_Location__c` already exist under `force-app/main/submissionApi/objects/`), only **one** new child SObject is actually needed:

| Object | Status | Parent | Purpose |
|---|---|---|---|
| `RI_Beneficiary__c` | **NEW — created in Phase 1** | Master-detail to `VRNA__Policy__c` | Life-policy beneficiaries. Fields: `First_Name__c`, `Middle_Name__c`, `Last_Name__c`, `Relationship__c` (picklist), `Percentage__c`, `Type__c` (primary / contingent), `Date_of_Birth__c`, `Legacy_BeneficiaryId__c`, optional `Submission__c` shortcut lookup. **No SSN field** — see ADR-006 §D3. The `RI_` prefix matches the convention used by `RI_Coverage__c` and `RI_Location__c`. |
| `RI_Coverage__c` | Existing | Master-detail to `VRNA__Policy__c` | Coverages. Add `Per_Disablement_Limit__c` field in Phase 2 to support the spec's `roadside_assistance` coverage. |
| `RI_Location__c` | Existing | Master-detail to `VRNA__Policy__c` | BOP / commercial-property locations. No structural change needed; add an optional `Submission__c` shortcut lookup in Phase 2 if desired. |

Rationale for the floor of one new object: beneficiaries are a queryable repeatable entity ("who are the beneficiaries on this life policy?") with no current home. Locations and coverages would have qualified for new objects too, but they already exist under the same `RI_*` convention — earlier ADR drafts proposed creating duplicates because the inventory missed them. **`Submission_Location__c` and `Beneficiary__c` (without prefix) are not created** — `RI_Location__c` and `RI_Beneficiary__c` are the right names.

### D5. Stash on `VRNA__Policy__c` (JSON or new fields) — for thin/never-queried structures

Three structures get either JSON-stashed on `VRNA__Policy__c.Policy_Details_JSON__c` or expressed as flat fields, depending on size:

- **`umbrella.underlyingPolicies[]`** — JSON. Just policy numbers and LOB strings; no fields to query individually.
- **`generalLiability.additionalInsureds[]`** — JSON. Names + addresses; rarely needs to be queried in the CRM.
- **`workersComp.classificationCodes[]`** — JSON. NCCI code, payroll, rate; tabular but rarely surfaced individually.
- **`generalLiability` flat fields** (`annualRevenue`, `squareFootage`, `numEmployees`, `yearsInBusiness`, `priorLosses`, `operationsDescription`) — flat columns on `VRNA__Policy__c` if the managed package allows custom-field additions; otherwise nested in `Policy_Details_JSON__c`. **Investigate at Phase 2.**
- **`truckingOperations` flat fields** (`dotNumber`, `mcNumber`, `operationType`, `radiusOfOperation`, `commoditiesHauled`, `annualMileage`, `hazmtCertified`, `numPowerUnits`, `numTrailers`) — same as GL: flat columns on policy if possible, JSON otherwise.
- **`lifeInsured`** — flat columns on `VRNA__Policy__c` (one life policy = one insured). Use the existing primary contact for name fields where possible; add columns for `Tobacco_Use__c`, `Health_Class__c`, `Height_Inches__c`, `Weight_Lbs__c`, `Annual_Income__c`, `Existing_Coverage__c`.

The decision rule: **one column per scalar field if the package allows; one new SObject if the entity is repeatable AND queried; otherwise JSON.** No JSON-stash for fields that already have a column; no new SObject for one-off scalar blocks.

### D6. Existing `Proposed_Carrier__c` is the home for `quotedCarriers[]`

`Proposed_Carrier__c` already has `Carrier_Name__c`, `Quoting_Carrier_Code__c`, `Premium__c`, `Status__c`, `Source__c`, `Policy_Term__c`, plus a `Policy__c` lookup. The submission DTO's `quotedCarriers[]` maps directly onto it. No new object needed.

Add `Failure_Reason__c` (Text Area) if not already present; the spec carries `failureReason` for failed quotes.

### D7. Fields with no schema home — confirm or create at Phase 2

The following DTO fields could not be matched to existing columns during the inventory pass. Each gets resolved in Phase 2 (DTO additions):

- `property.electrical.updated`, `property.electrical.updateYear`
- `mortgagee.loanNumber`
- `mortgagee.address.*` (separate from `Property__c.Property_Street__c` etc.)
- `Coverage.perDisablementLimit`

Resolution rule: if `Property__c` / `VRNA__Coverage__c` allows a new custom field, add it. If `VRNA__Coverage__c` is locked by the managed package (likely), `perDisablementLimit` lives in `Policy_Details_JSON__c` keyed by coverage external id. Each field's resolution is captured as a one-line update to the Phase 2 PR.

## Consequences

### Positive
- Submission has its own first-class SObject. `Quote_Request__c` stays focused on rating; cross-concept entanglement is removed.
- Property sub-objects map to real columns, so `Property__c` queries (e.g., "homes without burglar alarm") work without parsing JSON. ADR-006's JSON-stash strategy shrinks to a few genuinely-no-home leftovers.
- The duplicate audit log, canonicalized envelope, and per-policy outcomes all live on the right record (`Submission__c`), not on the wrong record (`Quote_Request__c`).
- Beneficiaries and locations are queryable as related lists — useful in the agent UI without writing custom Apex/LWC.
- The existing `VRNA__Policy__c.Submission_Id__c` field's purpose ("groups policies created from the same submission") finally has a parent it can join to.

### Negative
- **Two new SObjects**, two new lookup fields on existing objects, plus an unknown number of column additions on `VRNA__Policy__c` and `Property__c`. Larger schema-change footprint than the previous (incorrect) plan.
- The Phase 5 dedupe matcher, Phase 6 GET-reshape replay, and Phase 1 callback cleanup all need to point at `Submission__c` instead of `Quote_Request__c` — earlier ADRs need amendments.
- `RI_SubmissionRestApi`, `RI_SubmissionIngestService`, `RI_SubmissionPolicyQueueable` all read/write `Quote_Request__c` today. Migrating them to write `Submission__c` is real work — though it largely consists of swapping the SObject type and the field references.
- Existing data on `Quote_Request__c` (callback fields, `JSON_Payload__c`, `Submission_Id__c`, `Ingest_Result_JSON__c`) does not need to be migrated — those rows continue to exist as historical rating attempts. New submission ingests write to `Submission__c` only.

### Neutral
- This pushes Phase 1 (renames + callback cleanup) to also include creating `Submission__c` and migrating the ingest service to use it. Phase 1 grows in scope from "low-risk hygiene" to "low-risk hygiene + new SObject creation." Reflect in ADR-005's sequencing notes.

## Alternatives Considered

**Reuse `Quote_Request__c` as the submission envelope.** Original (incorrect) approach. Rejected for the reasons in §Context.

**Reuse `Underwriting_Submission__c`.** It is the closest-named existing object, but its workflow is UW review (with Status, UW_Owner, Reasons-for-submission, Lost/Won timestamps), not API ingest. Repurposing it would entangle two unrelated workflows. Rejected.

**Make `Submission__c` a master-detail child of `Account__c`.** Rejected. The submission can arrive before the account is matched (per ADR-009 the matcher may match by natural key); master-detail forces a parent-known-on-insert constraint that breaks the ingest flow.

**Put property sub-objects on `VRNA__Policy__c.Policy_Details_JSON__c` (per old ADR-006).** Rejected. `Property__c` already has columns for these fields; the JSON stash would create a parallel, divergent representation.

**Create separate SObjects for every missing block (umbrella underlying policies, GL additional insureds, WC class codes, trucking operations).** Rejected for blocks that are write-once-and-never-queried-individually. Two new objects (Beneficiary, Location) is the right floor; six is over-engineering.

**Skip `Submission__c` and use the existing `VRNA__Policy__c.Submission_Id__c` as the only group key (no parent record).** Rejected. The envelope has metadata (source, channel, submitted_at, ingest status, callbacks-once-they-existed, raw payload, canonical payload, dupes summary) that does not fit on a per-policy text field. Also breaks the GET endpoint — there's nothing to GET if there's no record.

## Open Questions

- **`VRNA__Coverage__c` extensibility.** Is the managed package configured to allow custom fields on Coverage (e.g., `Legacy_CoverageId__c`, `perDisablementLimit`)? If not, ADR-009's coverage-level external-id-based dedupe needs to fall back to natural-key only, and `perDisablementLimit` lives in `Policy_Details_JSON__c`. **Resolve before Phase 2.**
- **Should `Beneficiary__c` and `Submission_Location__c` get a direct lookup to `Submission__c` as well as to `VRNA__Policy__c`?** Lean yes — supports the GET-reshape walk (envelope → all children) without needing a hop through Policy. Costs one extra lookup field per object. Cheap.
- **Trucking operations: object or column block?** Nine fields, populated only on trucking LOBs. If the managed package allows additions on `VRNA__Policy__c`, columns are simpler. If not, a `Trucking_Operation__c` child object (1:1 with Policy) avoids JSON-stashing structured data.
- **Life insured: contact-or-fields?** Reusing the primary contact for `firstName`, `lastName`, `dateOfBirth`, `gender`, `maritalStatus`, `occupation` keeps data normalized. The life-rating-specific fields (`tobaccoUse`, `healthClass`, `heightInches`, `weightLbs`, `annualIncome`, `existingCoverage`) need a home — fields on `VRNA__Policy__c` if the package allows, otherwise a small `Life_Insured__c` child.
- **Should we backfill `Submission__c` records from existing `Quote_Request__c` rows that were created via the v1 submission API?** Lean no — historical envelopes stay on `Quote_Request__c`; only new ingests write `Submission__c`. The cost of a backfill outweighs the benefit (audit-only access to old records can hit `Quote_Request__c` directly).

---

## Appendix A: Object Diagram

### A.1 ASCII tree

```
Submission__c                     ← NEW (the ingest envelope)
├─ Account__c            Lookup → Account                  (matched/created from envelope.account)
├─ Primary_Contact__c    Lookup → Contact                  (the contact with isPrimary: true)
│
└─ children: VRNA__Policy__c (1:N — one envelope produces one or more policies)
    │   linked via VRNA__Policy__c.Submission__c (Lookup, NEW field)
    │
    ├─ Driver__c                  (existing, custom)        1:N from policy
    │     Policy__c lookup, Account__c lookup
    │
    ├─ Vehicle__c                 (existing, custom)        1:N from policy
    │     Policy__c lookup, Account__c lookup,
    │     Primary_Driver__c lookup → Driver__c
    │
    ├─ Property__c                (existing, custom)        1:1 from policy (homeowners only)
    │     Policy__c lookup, Account__c lookup
    │     • mortgagee fields embedded as columns
    │     • basement / hvac / electrical / security /
    │       fireProtection / exposures = direct columns
    │
    ├─ VRNA__Coverage__c          (existing, MANAGED)       1:N from policy
    │     Policy__c lookup (managed package)
    │
    ├─ Beneficiary__c             ← NEW                     1:N from policy (life only)
    │     Policy__c lookup, Submission__c lookup
    │
    ├─ Submission_Location__c     ← NEW                     1:N from policy (BOP / commercial property)
    │     Policy__c lookup, Submission__c lookup
    │
    └─ Proposed_Carrier__c        (existing, custom)        1:N from policy (quotedCarriers[])
          Policy__c lookup
```

**JSON sidecar on `VRNA__Policy__c.Policy_Details_JSON__c`** (entities with no column home and no query-driven use case):

- `umbrella.underlyingPolicies[]`
- `generalLiability.additionalInsureds[]`
- `workersComp.classificationCodes[]`
- `Coverage.perDisablementLimit` (only if VRNA managed package blocks adding the column)

### A.2 Mermaid ER diagram

```mermaid
erDiagram
    Submission ||--o{ VRNA_Policy : "has policies"
    Submission }o--|| Account : "resolves to"
    Submission }o--o| Contact : "primary contact"
    Submission ||--o{ Beneficiary : "shortcut"
    Submission ||--o{ Submission_Location : "shortcut"

    Account ||--o{ Contact : "has"
    Account ||--o{ VRNA_Policy : "owns"

    VRNA_Policy ||--o{ Driver : "has"
    VRNA_Policy ||--o{ Vehicle : "has"
    VRNA_Policy ||--o| Property : "has (homeowners)"
    VRNA_Policy ||--o{ VRNA_Coverage : "has"
    VRNA_Policy ||--o{ Beneficiary : "has (life)"
    VRNA_Policy ||--o{ Submission_Location : "has (BOP/CP)"
    VRNA_Policy ||--o{ Proposed_Carrier : "quoted carriers"

    Driver }o--|| Account : "belongs to"
    Vehicle }o--|| Account : "belongs to"
    Vehicle }o--o| Driver : "primary driver"
    Property }o--|| Account : "belongs to"

    Submission {
        Text Submission_External_Id__c PK
        Lookup Account__c FK
        Lookup Primary_Contact__c FK
        Picklist Source__c
        Picklist Channel__c
        Text Agent_Code__c
        DateTime Submitted_At__c
        Picklist Ingest_Status__c
        LongText Raw_Payload_JSON__c
        LongText Canonical_Envelope_JSON__c
        LongText Duplicate_Summary_JSON__c
        LongText Policy_Outcomes_JSON__c
        Text API_Version__c
    }

    Account {
        Text Legacy_AccountId__c PK
        Text FirstName
        Text LastName
        Email Email
        Phone Phone
        Picklist Customer_Type__c
        Text DBA__c
        Text FEIN__c
        Picklist Entity_Type__c
    }

    Contact {
        Text Legacy_ContactId__c PK
        Lookup AccountId FK
        Text FirstName
        Text LastName
        Email Email
        Boolean Is_Primary__c
        Picklist Contact_Role__c
    }

    VRNA_Policy {
        Text Legacy_PolicyId__c PK
        Lookup Submission__c FK
        Text Submission_Id__c
        Lookup Account__c FK
        Picklist VRNA_Policy_Type__c
        Picklist Department__c
        Date Effective_Date__c
        Date Expiration_Date__c
        LongText Policy_Details_JSON__c
    }

    Driver {
        Text Legacy_DriverId__c PK
        Lookup Account__c FK
        Lookup Policy__c FK
        Text First_Name__c
        Text Last_Name__c
        Date Date_of_Birth__c
        Text Driver_License__c
        Boolean Is_Primary__c
    }

    Vehicle {
        Text Legacy_VehicleId__c PK
        Lookup Account__c FK
        Lookup Policy__c FK
        Lookup Primary_Driver__c FK
        Text VIN__c
        Number Year__c
        Text Make__c
        Text Model__c
    }

    Property {
        Lookup Account__c FK
        Lookup Policy__c FK
        Picklist Dwelling_Type__c
        Picklist Dwelling_Occupancy__c
        Number Year_Built__c
        Number Square_Footage__c
        Boolean Basement__c
        Picklist Air_Conditioning_Type__c
        Picklist Burglar_Protection_Device__c
        Text Mortgagee_Full_Name__c
    }

    VRNA_Coverage {
        Lookup Policy__c FK
        Picklist Type__c
        Number Limit__c
        Number Deductible__c
    }

    Beneficiary {
        Text Legacy_BeneficiaryId__c PK
        Lookup Policy__c FK
        Lookup Submission__c FK
        Text First_Name__c
        Text Last_Name__c
        Picklist Relationship__c
        Number Percentage__c
        Picklist Type__c
    }

    Submission_Location {
        Text Legacy_LocationId__c PK
        Lookup Policy__c FK
        Lookup Submission__c FK
        Boolean Is_Primary__c
        Picklist Building_Ownership__c
        Number Building_Limit__c
    }

    Proposed_Carrier {
        Lookup Policy__c FK
        Text Carrier_Name__c
        Text Quoting_Carrier_Code__c
        Number Premium__c
        Picklist Status__c
        Text Failure_Reason__c
    }
```

### A.3 Cardinality summary

| Relationship | Cardinality | Notes |
|---|---|---|
| `Submission__c` ↔ `Account` | N:1 | Many submissions per account over time |
| `Submission__c` ↔ `Contact` (Primary_Contact__c) | N:1 (optional) | The contact marked `isPrimary: true` |
| `Submission__c` ↔ `VRNA__Policy__c` | 1:N | The whole point — one envelope, one or more policies |
| `Submission__c` ↔ `Beneficiary__c`, `Submission_Location__c` | 1:N (shortcut) | Optional direct lookup for the GET-reshape walk |
| `VRNA__Policy__c` ↔ `Driver__c` / `Vehicle__c` / `VRNA__Coverage__c` / `Beneficiary__c` / `Submission_Location__c` / `Proposed_Carrier__c` | 1:N | Standard child collections |
| `VRNA__Policy__c` ↔ `Property__c` | 1:1 | Homeowners only |
| `Account` ↔ `Contact` | 1:N | Standard |
| `Vehicle__c` ↔ `Driver__c` (Primary_Driver__c) | N:1 (optional) | Resolved post-match by license-number lookup |

---

## Appendix B: Field-Level DTO → SObject Mappings

### B.1 `account` → **Account** (standard, existing)

| DTO field | SF column | Notes |
|---|---|---|
| `accountId` | `Legacy_AccountId__c` | Existing external id |
| `type` | `Customer_Type__c` (or equivalent picklist) | |
| `firstName`, `middleName`, `lastName` | standard `FirstName` / `LastName` (Person Account) or custom | |
| `email`, `phone` | standard fields | |
| `dateOfBirth` | existing custom column | |
| `mailingAddress.*`, `physicalAddress.*`, `billingAddress.*` | standard address fields | |
| `agency`, `branch` | custom columns | |
| `paymentPreference`, `referralSource` | custom columns | |
| `status` | `Customer_Status__c` | Existing — used by soft-delete |

### B.2 `business` → fields on **Account** (commercial)

| DTO field | SF column |
|---|---|
| `legalName` | `Name` (or `Legal_Name__c`) |
| `dba` | `DBA__c` |
| `entityType` | `Entity_Type__c` (picklist matching the enum from spec) |
| `fein` | `FEIN__c` |
| `yearsInBusiness`, `annualRevenue`, `fullTimeEmployees`, `partTimeEmployees` | individual columns |
| `industryCode`, `industryDescription` | NAICS columns |
| `primaryAddress.*` | standard address fields |

### B.3 `contacts[]` → **Contact** (standard, existing)

| DTO field | SF column |
|---|---|
| `contactId` | `Legacy_ContactId__c` |
| `firstName`, `middleName`, `lastName` | standard |
| `email`, `phone`, `mobilePhone` | standard |
| `dateOfBirth`, `gender`, `maritalStatus`, `occupation` | custom columns |
| `role` | `Contact_Role__c` |
| `isPrimary` | `Is_Primary__c` |
| `consent.allowTexting`, `consent.allowEmail`, `consent.allowVoice` | three boolean columns |
| `mailingAddress.*` | standard address fields |
| (parent) | `AccountId` standard lookup → Account |

### B.4 `policies[]` → **VRNA__Policy__c** (managed, existing)

| DTO field | SF column |
|---|---|
| `policyId` | `Legacy_PolicyId__c` |
| `accountId` | `Legacy_AccountId__c` (denormalized; existing) |
| `submissionId` | `Submission_Id__c` (existing text grouper) |
| (relationship) | `Submission__c` (NEW Lookup → `Submission__c`) |
| `lineOfBusiness` | `VRNA__Policy_Type__c` (mapped via existing LOB→type table) |
| `department` | `Department__c` |
| `policyNumber`, `status`, `effectiveDate`, `expirationDate`, `boundDate`, `term`, `remarks` | individual columns |
| `riskAddress.*` | individual address columns |
| `carrier.{name, code, quoteNumber}` | `VRNA__Carrier__c` (or text), `Carrier_Code__c`, `Quote_Number__c` |
| `premium.{annual, currency, target, initialAmountCollected}` | `VRNA__Initial_Premium_Amount__c`, `CurrencyIsoCode`, etc. |
| `billing.{frequency, type, payMode, paymentMethod}` | individual columns |
| `flags.*` (8 flags) | individual boolean columns (existing) |
| `lifeInsured.{tobaccoUse, healthClass, heightInches, weightLbs, annualIncome, existingCoverage}` | flat columns on policy (NEW where missing — Phase 2) — or `Life_Insured__c` child if package blocks |
| `truckingOperations.*` (9 fields) | flat columns on policy (NEW where missing) — or JSON if managed package blocks |
| `generalLiability.{annualRevenue, squareFootage, numEmployees, yearsInBusiness, priorLosses, operationsDescription}` | flat columns on policy (NEW where missing) — or JSON if managed package blocks |
| `umbrella.underlyingPolicies[]` | JSON in `Policy_Details_JSON__c` |
| `generalLiability.additionalInsureds[]` | JSON in `Policy_Details_JSON__c` |
| `workersComp.classificationCodes[]` | JSON in `Policy_Details_JSON__c` |

### B.5 `policies[].drivers[]` → **Driver__c** (existing, custom)

| DTO field | SF column |
|---|---|
| `driverId` | `Legacy_DriverId__c` |
| `firstName`, `middleName`, `lastName` | `First_Name__c`, `Middle_Name__c`, `Last_Name__c` |
| `dateOfBirth` | `Date_of_Birth__c` |
| `licenseNumber` | `Driver_License__c` |
| `licenseState`, `licenseClass`, `licenseStatus` | individual columns |
| `firstLicensedDate` | `Date_First_Licensed__c` |
| `yearsExperience` | derived or new column |
| `gender`, `maritalStatus`, `occupation`, `industry` | individual columns |
| `mvrStatus` | NEW column (Phase 2) |
| `relationship`, `isPrimary` | existing columns |
| (parent) | `Account__c` lookup, `Policy__c` lookup |

### B.6 `policies[].vehicles[]` → **Vehicle__c** (existing, custom)

| DTO field | SF column |
|---|---|
| `vehicleId` | `Legacy_VehicleId__c` |
| `vin`, `year`, `make`, `model` | standard columns |
| `usage`, `ownershipType`, `vehicleType`, `bodyType`, `color`, `fuelType`, `driveSystem` | individual columns |
| `annualMileage`, `commuteOneWayMiles`, `registeredState`, `purchaseDate`, `costNew`, `insuredValue` | individual columns |
| `gvwr`, `vehicleClass`, `radiusOfOperation` | individual columns (existing or new for trucking) |
| `features.{antiLockBrakes, antiTheft, multiVehicleDiscount}` | `Anti_Lock_Brakes__c`, `Anti_Theft_Device__c`, `Multi_Vehicle_Discount__c` |
| `garageAddress.*` | `Address1Garage__c` etc. (existing) |
| `primaryDriverRef` (driver license number) | `Legacy_Primary_DriverId__c` (existing); server resolves to `Primary_Driver__c` lookup post-match |
| (parent) | `Account__c` lookup, `Policy__c` lookup |

### B.7 `policies[].property` → **Property__c** (existing, custom — homeowners only)

| DTO field | SF column |
|---|---|
| `address.*` | `Property_Street__c`, `City__c`, `Property_Zip_Code__c`, `County__c`, etc. |
| `dwellingType` | `Dwelling_Type__c` |
| `occupancy` | `Dwelling_Occupancy__c` |
| `use` | `Dwell_Use__c` |
| `yearBuilt` | `Year_Built__c` |
| `squareFeet` | `Square_Footage__c` |
| `valuation.replacementCost` | `Dwelling_Replacement_Cost__c` |
| `valuation.purchasePrice`, `purchaseDate` | `Purchase_Amount__c`, `Purchase_Date__c` |
| `valuation.assessedMarketValue` | `Assessed_Market_Value__c` |
| `constructionType`, `constructionStyle` | `Construction_Type__c`, `Construction_Style__c` |
| `buildingQuality`, `condition` | `Building_Quality__c`, `Building_Condition__c` |
| `roofMaterial` | `Roof_Material_Type__c` |
| `basement.present`, `basement.type` | `Basement__c`, `Basement_Type__c` |
| `hvac.airConditioning` | `Air_Conditioning_Type__c` |
| `electrical.updated`, `electrical.updateYear` | NEW columns (Phase 2 — see §D7) |
| `security.burglarAlarm` | `Burglar_Protection_Device__c` |
| `security.doorLocks` | `Door_Locks__c` |
| `fireProtection.distanceToHydrantFt` | `Distance_To_Fire_Hydrant__c` |
| `fireProtection.distanceToStationMiles` | `Distance_To_Fire_Station__c` |
| `exposures.businessOnPremises` | `Business_On_Premises__c` |
| `exposures.animals` | `Animal_Exposure__c` |
| `mortgagee.name` | `Mortgagee_Full_Name__c` |
| `mortgagee.loanNumber` | NEW column (Phase 2) |
| `mortgagee.address.*` | NEW address columns (Phase 2 — separate from Property's own address) |
| (parent) | `Account__c` lookup, `Policy__c` lookup |

### B.8 `policies[].coverages[]` → **VRNA__Coverage__c** (managed, existing)

| DTO field | SF column |
|---|---|
| `coverageId` | `Legacy_CoverageId__c` (NEW — only if package allows) |
| `type`, `coverageCode` | individual columns |
| `perPersonLimit`, `perOccurrenceLimit`, `aggregateLimit`, `limit`, `deductible`, `deductibleType`, `faceAmount`, `dailyLimit`, `maxDays`, `appliesTo`, `waitingPeriodDays`, `percentOfA` | individual columns |
| `perDisablementLimit` | NEW column if package allows; else JSON in `VRNA__Policy__c.Policy_Details_JSON__c` keyed by coverage external id |
| (parent) | Policy lookup (managed) |

### B.9 `policies[].beneficiaries[]` → **Beneficiary__c** (NEW, life only)

| DTO field | SF column |
|---|---|
| (external id) | `Legacy_BeneficiaryId__c` |
| `firstName`, `middleName`, `lastName` | individual columns |
| `relationship` | `Relationship__c` (picklist) |
| `percentage` | `Percentage__c` |
| `type` | `Type__c` (primary / contingent) |
| `dateOfBirth` | `Date_of_Birth__c` |
| `ssn` | **rejected at API boundary, not stored** (per ADR-006 §D3) |
| (parents) | `Policy__c` lookup → `VRNA__Policy__c`, `Submission__c` lookup |

### B.10 `policies[].locations[]` → **Submission_Location__c** (NEW, BOP / commercial property)

| DTO field | SF column |
|---|---|
| (external id) | `Legacy_LocationId__c` |
| `address.*` | individual address columns |
| `isPrimary` | `Is_Primary__c` |
| `buildingOwnership` | `Building_Ownership__c` (picklist) |
| `yearBuilt`, `squareFeet`, `roofYear` | numeric columns |
| `constructionType` | `Construction_Type__c` (picklist) |
| `occupancyType` | `Occupancy_Type__c` (picklist) |
| `buildingLimit`, `businessPersonalPropertyLimit` | currency columns |
| `sprinklerSystem`, `alarmSystem` | boolean columns |
| (parents) | `Policy__c` lookup → `VRNA__Policy__c`, `Submission__c` lookup |

### B.11 `policies[].quotedCarriers[]` → **Proposed_Carrier__c** (existing, custom)

| DTO field | SF column |
|---|---|
| `name` | `Carrier_Name__c` |
| `code` | `Quoting_Carrier_Code__c` |
| `quoteNumber` | `Quote_Number__c` (existing) |
| `premium` | `Premium__c` |
| `status` | `Status__c` |
| `term` | `Policy_Term__c` |
| `failureReason` | `Failure_Reason__c` (NEW if missing) |
| (parent) | `Policy__c` lookup |
