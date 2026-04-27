# ADR-001: Credential Storage Shape

- **Status:** Proposed
- **Date:** 2026-04-23
- **Scope:** Centralized Carrier Credential Management (CCM) module — replaces Enigma + Briza-external storage
- **Deciders:** Renegade Engineering

## Context

The target CCM store must hold credentials for **both Personal Lines** (historically Enigma: `username / password / subCode`, uniform per carrier) and **Commercial Lines** (historically Briza, wildly heterogeneous per carrier):

| Carrier | Fields |
|---|---|
| Chubb | `producerCode`, `contractNumber`, `appId`, `appKey` |
| Markel | `portalUsername`, `agencyId`, `apiKey` |
| Coterie | `secretKey`, `agencyExternalId`, `publishableKey` |
| AmTrust | `username`, `password`, `agentContactId`, `agentContactName` |
| Coalition | `username`, `password` |

Some fields are **per-agent (public)**, others are **org-level (private — stored today in `Carrier_Mapper__mdt`)**. The shape must accommodate both, and must not require a schema migration every time a new carrier is onboarded.

## Options

### (A) Wide, nullable columns on one parent object
Add every field a carrier might need (`Username__c`, `Password__c`, `Producer_Code__c`, `Contract_Number__c`, `App_Id__c`, `App_Key__c`, …) as nullable fields on `Carrier_Credential__c`.

- ✅ Simple SOQL, native FLS per field.
- ❌ Object grows unbounded; every new carrier = deploy. Sparse data; half the columns null for any given row. Field-limit risk long-term.
- ❌ Semantic overloading (same column used by multiple carriers for different meanings).

### (B) Single encrypted JSON blob on parent
One LongTextArea field `Credential_Payload__c` holds an encrypted JSON object; schema is enforced by `Carrier_Credential_Schema__mdt` at application layer.

- ✅ Onboarding a new carrier = add an mdt record, no deploy to object.
- ✅ Single encryption operation per save.
- ❌ Opaque to SOQL — cannot filter, cannot FLS per field, cannot Field-History individual fields.
- ❌ Partial updates require decrypt → mutate → re-encrypt (more round-trips, more key exposure).
- ❌ Audit logs are less granular.

### (C) Parent object + child key/value rows **(recommended)**
`Carrier_Credential__c` parent holds metadata (tenant, carrier, agent, LOB, state, verification status). `Carrier_Credential_Field__c` child holds one row per credential field with `Key__c`, `Value__c` (encrypted), `Is_Secret__c`.

- ✅ Onboarding = mdt record only, no object deploy.
- ✅ FLS-per-field effectively preserved (via `Is_Secret__c` + sharing on the child).
- ✅ Partial updates are native DML.
- ✅ Encryption applied per-value; value size matches Salesforce encryption primitives.
- ✅ Audit trail per field via Field History on child.
- ❌ N encryption operations per save (mitigable with batching).
- ❌ Reads require subquery / join.
- ❌ Master-Detail limit of 2 consumed.

## Decision

**Adopt Option (C): parent + child k/v.**

## Rationale

- FLS and audit granularity are non-negotiable for a credential store holding multiple tenants' secrets.
- Heterogeneous schemas at app layer (via `Carrier_Credential_Schema__mdt`) keep onboarding frictionless.
- Cost (N encryption ops, one subquery per read) is deterministic and bounded (~3–6 fields per carrier, ≤200 bytes/field).

## Consequences

- Writes perform N calls to `RI_CCM_IEncryptionProvider.encrypt`; reads perform N calls to `.decrypt`. Plan for batch encryption in save path.
- A single "credential" is an aggregate, not a row. All service-layer APIs return/accept the aggregate DTO, never raw child rows.
- `Carrier_Credential_Schema__mdt` becomes load-bearing — every supported carrier needs a record before its credentials can be stored.
- Validation is app-layer only. Unknown keys must be rejected in `RI_CCM_SchemaResolver` to prevent typo'd fields from leaking into the store.
- Future move to Option (B) possible without breaking the service API (DTO stays aggregate).

## Open Questions

- Should `Carrier_Credential_Field__c` use Master-Detail or Lookup to parent? **Recommend M-D** for cascade delete + inherited sharing.
- Field History Tracking on `Value__c` — default off (avoids writing encrypted deltas to history); revisit if audit calls for it.
