# MCP API vs Submission API — Gap Analysis

**Date:** 2026-05-11
**Sources:**
- MCP API spec (`docs/openapi/mcp-api.yaml`, v4.0.0, 4,560 lines)
- Submission API spec (`docs/openapi/submission-api.yaml`, v2.0.0, post-release/qa-bijaya/1.0.0)

## Summary

The two APIs serve fundamentally different surfaces and overlap less than the names suggest. The MCP API is **outbound/read-heavy** — it powers the AI assistant (Prixa) and the MCP server, exposing pipeline views, activities, documents, communications, and policy actions. The Submission API is **inbound/write-heavy** — it ingests partner submission envelopes and mirrors CRUD on the core entities (Account, Contact, Policy, Agency).

This analysis is split into:
1. **Field-level gaps** — fields MCP exposes that Submission misses (or stashes in JSON when it shouldn't). These are the quick wins.
2. **Endpoint-level gaps** — capabilities MCP offers that Submission doesn't. Most of these are **out of scope** for Submission; flagging them helps decide.
3. **Recommendations + plan**.

---

## 1. Field-level gaps (highest-value findings)

The MCP API references **several managed-package fields on `VRNA__Policy__c`** that I previously assumed didn't exist (because they're not in local source). MCP uses them as relationships and direct columns. These are:

| Field | Submission's current handling | MCP's handling | Gap | Fix |
|---|---|---|---|---|
| `VRNA__Issuing_Carrier__c` (Lookup) | JSON-stashed as `issuingCarrier` (text) | Relationship `VRNA__Issuing_Carrier__r` | **Should be a real column write** | Accept Carrier external id; resolve to SF Id on write; project as `IssuingCarrierRef` on read |
| `VRNA__Account_Manager__c` (Lookup → User) | JSON-stashed as `accountManager` (text) | Relationship `VRNA__Account_Manager__r` | **Should be a User lookup** | Accept Username on write; resolve to User Id; project as `UserRef` on read |
| `VRNA__House__c` (Checkbox) | JSON-stashed as `house` (string) | Direct field | **Should be a real boolean column** | Map from `flags.isHouse` to the column |
| `VRNA__Prior_Expired_Policy__c` (Lookup → Policy) | JSON-stashed as `priorExpiredPolicy` (text) | Relationship | **Should be a Policy lookup** | Accept Legacy_PolicyId__c external id on write; resolve to SF Id; project as `PolicyRef` |
| `VRNA__Superseded_By__c` (Lookup → Policy) | JSON-stashed as `supersededBy` (text) | Direct relationship | **Should be a Policy lookup** | Same pattern as `priorExpiredPolicy` |
| `VRNA__Agency_Code__c` (Text) | JSON-stashed as `agencyCode` | Direct field | **Should be a real text column** | Plain field assignment |
| `VRNA__Annualized_Premium__c` (Number) | Not surfaced (I assumed it was `Calculated_Annualized_Premium__c`) | Direct field | **Should be projected on read** | Add as `annualizedPremium` to PolicyReadDTO |
| `VRNA__Target_Premium__c` (Number) | Buried inside `premium.target` | Direct field | Surface independently | Already adequate; consider top-level `targetPremium` for symmetry |
| `VRNA__Cancellation_Reason__c` (Picklist) | Missing | Direct field | **Should be a column** | Add to PolicyDTO; map on write/read |
| `Renewal_Summary__c`, `Comparison_Summary__c`, `Policy_Summary__c` (Long text) | Missing | Read-only projections | Add to GET response only | Useful for downstream consumers reading a policy |
| `VRNA__Total_In_Force_PL_Policies__c`, `VRNA__Total_In_Force_CL_Policies__c`, `VRNA__Total_Policies__c`, `VRNA__Total_Cancelled_Non_Renewed_Policies__c`, `VRNA__Next_Renewal_Date__c` (Account) | Missing from Account read DTO | Direct fields on AccountContext | Add to AccountReadDTO | Useful aggregates |
| `VRNA__House_Account__c`, `VRNA__Pop_up_Alert__c`, `VRNA__Notes__c`, `Language_Preference__c` (Account) | Missing | Direct fields | Add to AccountReadDTO | These are user-facing metadata |
| `VRNA__Cell_Phone__c`, `VRNA__Middle_Name__c`, `VRNA__Prefix__c`, `VRNA__Gender__c` (Account) | Partial coverage | Direct fields | Round-trip on Account DTO | Trivial additions |

**Bottom line:** 6 of my JSON-stashed Policy fields (`issuingCarrier`, `accountManager`, `house`, `priorExpiredPolicy`, `supersededBy`, `agencyCode`) have actual managed-package columns. They should be real column reads/writes, not JSON. This is the biggest correction.

The earlier "do not create columns" rule from QA was about NOT creating new custom fields — but these aren't new; they already exist in the managed package. The Submission API just wasn't aware of them.

---

## 2. Endpoint-level gaps

MCP exposes **45 endpoints across 15 domains**. Submission has **31 endpoints across 8 domains**.

| Domain | MCP endpoints | Submission has? | Gap recommendation |
|---|---|---|---|
| **Pipeline views** (renewal, policy, cancellation, lead pipelines + counts + counters) | 11 endpoints | ❌ none | **Out of scope.** Pipelines are aggregation/dashboard concerns, not ingest. Refer integrators to MCP. |
| **Policy actions** (follow-up, mark-lost, send portal links, update follow-up) | 4 endpoints | ❌ none | **Out of scope.** Actions are workflow concerns, distinct from ingest. Refer integrators to MCP. |
| **Communication** (SMS, templates, contacts-for-messaging, messages timeline) | 4 endpoints | ❌ none | **Out of scope.** Submission API has no messaging surface; that's a separate channel. |
| **Activities** (tasks, notes, timeline, prior policy activities) | 5 endpoints | ❌ none | **Selectively in scope** for round-trip auditability. Recommend: add `GET /api/v2/submissions/{id}/activities` to surface tasks created downstream of an ingest. Low priority. |
| **Documents** (items, request, update status) | 3 endpoints | ❌ none | **Selectively in scope** if document requirements should be derivable from a submission. Recommend: add documents block to `GET /api/v2/policies/{id}` (read-only). |
| **Carriers** (library, appointments, appointment states) | 3 endpoints | ❌ none — Submission has `quotedCarriers` on policy only | **Out of scope.** Carrier library/appointments are admin-side; Submission only cares about which carriers a policy was quoted with. |
| **Leads** (pipeline, count, assign, claim) | 4 endpoints | ❌ none | **Out of scope.** Lead handling is upstream of submission. |
| **AI Receptionist** (lookup) | 1 endpoint | ❌ none | **Out of scope.** Receptionist is conversational front-end. |
| **Policy Changes (Prixa)** (create, update status, reinstatement, check duplicate) | 4 endpoints | ❌ none | **Out of scope.** Submission ingests new policies; changes are post-issuance and belong to a change-management API. |
| **Quotes (Prixa)** (add quotes, get quotes for policy) | 2 endpoints | partial — Submission has `quotedCarriers` write only | **Selectively in scope.** Could add `GET /api/v2/policies/{id}/quotes` to surface persisted quotes. |
| **Context** (`GET /context/{recordId}`) | 1 endpoint | ❌ none | **Already in scope** via the new `GET /submissions/{id}` reshape (returns full envelope). For account-context, refer to MCP. |
| **Accounts/Policies search + lookup** | 4 endpoints | partial — Submission has list+by-id but no fulltext search | **Selectively in scope.** Submission's list endpoints filter by external id and `accountType`. Adding `POST /accounts/search` with text/phone/email search would help integrators dedupe before ingest. |

---

## 3. Plan — Phase 1 (field-level corrections, highest ROI)

Mechanical changes; no new SObjects or columns; just stop stashing what's already a real column.

**Migrate 6 fields from JSON-stash to column-backed in `RI_SubmissionPolicyQueueable`:**

- `issuingCarrier` → `VRNA__Issuing_Carrier__c` (Account lookup; resolve carrier code → Account Id with a small SOQL cache)
- `accountManager` → `VRNA__Account_Manager__c` (User lookup; resolve username → User Id, same pattern as `primaryProducer`)
- `house` → `VRNA__House__c` (boolean checkbox; also wire `flags.isHouse` to this column)
- `priorExpiredPolicy` → `VRNA__Prior_Expired_Policy__c` (Policy lookup; resolve external Policy Id → SF Id)
- `supersededBy` → `VRNA__Superseded_By__c` (same pattern as priorExpiredPolicy)
- `agencyCode` → `VRNA__Agency_Code__c` (text)

**Add to `RI_PolicyReadDTO` projections:**

- `annualizedPremium` from `VRNA__Annualized_Premium__c`
- `cancellationReason` from `VRNA__Cancellation_Reason__c`
- `accountManager`, `issuingCarrier`, `priorExpiredPolicy`, `supersededBy` as proper `UserRef` / `AccountRef` / `PolicyRef` objects (not strings)
- Read-only summaries: `renewalSummary`, `comparisonSummary`, `policySummary`

**Add to `RI_AccountReadDTO`:**

- Aggregate counters: `totalInForcePLPolicies`, `totalInForceCLPolicies`, `totalPolicies`, `totalCancelledNonRenewedPolicies`, `nextRenewalDate`
- `houseAccount` (Boolean), `popUpAlert`, `notes`, `languagePreference`
- `cellPhone`, `middleName`, `prefix`, `gender`

**Update OpenAPI spec + Postman collection + tests.**

**Effort:** ~1–2 commits, similar scope to the most recent policy-expansion work.

---

## 4. Plan — Phase 2 (endpoint additions, lower ROI but useful)

Only the items that genuinely belong on an ingest API:

1. **`GET /api/v2/policies/{id}/quotes`** — return `Proposed_Carrier__c` rows linked to the policy. Symmetric with the `quotedCarriers[]` write path.
2. **`GET /api/v2/policies/{id}/documents`** — read-only list of `Document_Item__c` records linked to the policy. (No write endpoint — document management is MCP territory.)
3. **`POST /api/v2/accounts/search`** — text + phone + email search to help integrators dedupe before ingest. Wraps the same selector logic the dedupe detector already uses internally.

**Skip:**
- Pipeline endpoints (use MCP)
- Policy actions (use MCP)
- SMS / communication (use MCP)
- Lead pipeline / assign (use MCP)
- Policy changes / Prixa (use MCP)
- Carrier admin (use MCP)
- AI Receptionist (use MCP)
- Activity timeline (use MCP)

**Effort:** 3 endpoints, ~2 commits.

---

## 5. Plan — Phase 3 (alignment, low priority)

- Update Submission API spec description to point integrators at MCP for the out-of-scope domains. One-paragraph addition to `docs/openapi/submission-api.yaml` description block.
- Add a doc note explaining why Submission writes `VRNA__Issuing_Carrier__c` while MCP reads `VRNA__Issuing_Carrier__r` — same field, different access pattern.

---

## Recommended order

1. **Phase 1 first** (field-level corrections) — directly addresses the QA feedback that prompted this comparison.
2. **Phase 2 quotes/documents/account-search** — symmetric with existing Submission surface.
3. **Phase 3 docs** — when there's a quiet pause.

Total estimated commits: 4–6. Each one similar in size to recent commits on this branch.

---

## Caveats

- The "managed-package field exists" determination is based on MCP's spec, not direct org introspection. If MCP's spec itself is stale, some of the fields above may not actually be on the qastageb policy. **Recommend verifying via `sfdx force:schema:sobject:describe -s VRNA__Policy__c` before committing the Phase 1 mapping.** A `--dry-run` deploy will also catch any missing-field errors.
- Phase 1 changes the persistence semantics: a field that was round-tripped through JSON will now round-trip through a column. **Note (2026-05-28):** the `Policy_Details_JSON__c` column was deleted from `VRNA__Policy__c` and the JSON-stash code path was removed (2026-05-27). The dedicated LOB-block sub-trees (`generalLiability`, `workersComp`, `umbrella`, `truckingOperations`, `lifeInsured`, top-level `mortgagee`) and `policies[].quotedCarriers[]` were subsequently retired from the wire schema (2026-05-28); their fields were merged onto `business` (operational data), `policies[].additionalInsureds[]` (GL), `policies[].classificationCodes[]` (WC), `policies[].property.mortgagee` (homeowners), and `contacts[]` (life insureds). Lookup-backed metadata (`issuingCarrier`, etc.) reads/writes from columns directly.
