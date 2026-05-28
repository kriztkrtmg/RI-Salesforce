# CAP Schema Gap-Resolution Plan

**Status:** Open — pending decision per field group
**Authors:** Aman Maharjan
**Last reviewed:** 2026-05-28
**Context:** After the schema simplification in the May 2026 refactor cycle (`f6efc8339`, `7ba6739ec`, follow-on commits), a non-trivial set of CAP request fields pass validation but have no Salesforce persistence target. Each is a "contract lie": the wire schema advertises a slot the caller can populate, but the value is silently dropped on insert. This document inventories every such field and lays out three options for resolving them.

Companion docs:

- `cap-sf-schema-mapping.md` — current per-field mapping; the "What's currently a gap" section overlaps with this plan.
- `submission-api.yaml` — wire schema; refers to dropped fields with persistence notes in the description block.

---

## The three options

Pick one disposition per field group (not necessarily the same option for all groups).

### Option A — Drop from schema

Remove the field from `RI_CapDTO` / `RI_CapPolicyDTO` (and from `submission-api.yaml`). Caller can no longer send the value; if they do, JSON deserialize silently ignores the unknown key.

| Pros | Cons |
|---|---|
| Schema = code = SF reality. Zero contract lies. | Caller integrators who built against the current schema break (if they were sending the field for forward-compat) — but the value was being dropped anyway, so behavior is functionally unchanged. |
| Smaller wire footprint. Less to validate, document, lint. | Re-adding later requires another schema migration cycle (caller version pinning). |
| No risk of accidentally persisting bad data via flow/automation that someone wires up later. | None of the partner integrations get a "future-proof" signal that the slot is coming. |

### Option B — Add SF columns + wire persistence

For each gap field, add a custom column on the right SObject (`Account`, `Driver__c`, `Vehicle__c`, etc.), update the queueable / ingest service to write it, and project it back on GET.

| Pros | Cons |
|---|---|
| Schema becomes truthful. Round-trip restored. | Each column adds a permset entry, FLS configuration, a deploy to every sandbox + prod, optionally a destructive manifest entry if later removed. |
| Future analytics / reporting can rely on the data being present. | Standard `Account` is a managed-package–adjacent object; new columns may face restricted picklists, layout review, or carrier-specific filtering. |
| Some columns already exist (`Account.AnnualRevenue`, `Account.Industry`, `Account.Website`) and just need a 4-line wire-up. | Adding columns for fields nobody actually populates is YAGNI. |
| Once persisted, the column shows up in reports / Lightning UI by default — caller benefit is immediate. | If business changes its mind on field naming/structure, the column rename has migration cost. |

### Option C — Keep accepting as forward-compat scaffolding (status quo)

Leave the field in the DTO + yaml. Document explicitly in the per-field notes that it's wire-only.

| Pros | Cons |
|---|---|
| Zero immediate code change. | Each accepted-but-dropped field is a contract lie until persistence catches up. |
| Partner integrators can mature their POST bodies ahead of SF. | Confusing on GET — caller sends `business.squareFootage`, gets it back as `null`. Looks like a bug. |
| Easy to flip to Option B later (just add column + wire it up — no DTO change). | Without enforcement, contract drift creeps in: someone will eventually assume the field persists because the schema says so. |

---

## Field-by-field inventory + recommended disposition

### Group 1 — Business fields I added in the May 2026 refactor (11 fields)

These were absorbed from the now-retired `generalLiability` and `truckingOperations` LOB blocks. They have no SF column today.

| Field | Origin | Recommended | Notes |
|---|---|---|---|
| `business.squareFootage` | from `generalLiability` | **A — drop** | No column. Pure forward-compat. Add back if GL-rating needs it. |
| `business.operationsDescription` | from `generalLiability` | **A — drop** | Free-form narrative; no SF column. |
| `business.priorLosses5yr` | from `generalLiability` | **A — drop** | Underwriting signal — belongs in `submission.underwriting` block if needed. |
| `business.dotNumber` | from `truckingOperations` | **B — wire up** | `Account.DOT_Number__c` **already exists** (surfaced on GET via read-only enrichment). Wire `applyAccountFields` to write it. ~3 lines. |
| `business.mcNumber` | from `truckingOperations` | **B — wire up** | Same — `Account.MC_Number__c` exists. ~3 lines. |
| `business.operationType` | from `truckingOperations` | **A — drop** | No column. Trucking ops are rating-time data anyway. |
| `business.radiusOfOperation` | from `truckingOperations` | **A — drop** | Same. |
| `business.annualMileage` | from `truckingOperations` | **A — drop** | Same. |
| `business.hazmtCertified` | from `truckingOperations` | **A — drop** | Same. |
| `business.numPowerUnits` | from `truckingOperations` | **A — drop** | Same. |
| `business.numTrailers` | from `truckingOperations` | **A — drop** | Same. |

**Net for Group 1:** drop 9 fields (Option A); wire up 2 fields (Option B — `dotNumber`, `mcNumber`).

### Group 2 — Pre-existing business gaps (8 fields)

These have been in the schema for the lifetime of CAP v2; documented gaps in `cap-sf-schema-mapping.md` § "What's currently a gap".

| Field | Recommended | Notes |
|---|---|---|
| `business.yearsInBusiness` | **B — wire up** if column exists; else **C — keep** | Check for `Account.Years_In_Business__c`. If absent, decision depends on whether anyone consumes it. |
| `business.annualRevenue` | **B — wire up** | Standard `Account.AnnualRevenue` exists (`double`, currency). Wire it. ~2 lines. |
| `business.fullTimeEmployees` | **A — drop** | No column. No standard analogue. |
| `business.partTimeEmployees` | **A — drop** | Same. |
| `business.industryCode` | **B — wire up** | NAICS code resolution. Pair with `Business_NAICS_Code__c` lookup on Account. ~10 lines (lookup resolution). |
| `business.industryDescription` | **B — wire up** | Standard `Account.Industry` (picklist). Wire it. ~2 lines. |
| `business.website` | **B — wire up** | Standard `Account.Website`. Wire it. ~2 lines. |
| `business.primaryAddress` | **A — drop** | Currently used as risk-address fallback only. Address already on mailingAddress; drop this duplicate. |

**Net for Group 2:** drop 3; wire 4 (`annualRevenue`, `industryCode`, `industryDescription`, `website`); decide on 1 (`yearsInBusiness`).

### Group 3 — Account top-level gaps

| Field | Recommended | Notes |
|---|---|---|
| `account.physicalAddress` | **A — drop** | Never used. Pre-existing gap. |

### Group 4 — Policy-level arrays I added in the May 2026 refactor

These survive the LOB-block retirement specifically because the user asked to keep them at policy level. No SF target today.

| Field | Recommended | Notes |
|---|---|---|
| `policies[].additionalInsureds[]` | **C — keep (forward-compat)** | GL co-insureds. The structure is a list of named parties with addresses. To persist, would need a new SObject like `RI_Additional_Insured__c` (master-detail to Policy). Easy to add later. Schema slot is useful as a marker for future work. |
| `policies[].classificationCodes[]` | **C — keep (forward-compat)** | WC class codes (NCCI). Same rationale — new SObject `RI_Classification_Code__c` would persist. Keeping the slot signals the intent. |

### Group 5 — Driver field gaps (3 fields)

| Field | Recommended | Notes |
|---|---|---|
| `drivers[].industry` | **A — drop** | No column. Pre-existing gap. |
| `drivers[].licenseClass` | **B — wire up** | CDL class (A/B/C). Required for trucker LOB per the picklist doc. Add `Driver__c.License_Class__c` if trucker is a real use case. Otherwise drop. |
| `drivers[].mvrStatus` | **A — drop** | `clean / minor_violations / major_violations`. Underwriting signal — could move to `submission.underwriting` block. |

### Group 6 — Vehicle field gaps (5 fields)

| Field | Recommended | Notes |
|---|---|---|
| `vehicles[].bodyType` | **A — drop** | No column. |
| `vehicles[].color` | **A — drop** | No column. |
| `vehicles[].vehicleType` | **A — drop** | No column. Different from `usage` (the `usage` enum does persist). |
| `vehicles[].gvwr` | **B — wire up** | Trucker-required per picklist doc. Needs `Vehicle__c.GVWR__c`. |
| `vehicles[].vehicleClass` | **B — wire up** | Trucker-required (class_1 through class_8). Needs `Vehicle__c.Vehicle_Class__c`. |

### Group 7 — Property mortgagee detail

| Field | Recommended | Notes |
|---|---|---|
| `property.mortgagee.loanNumber` | **B — wire up** | `Property__c.Mortgagee_Loan_Amount__c` exists for amount; need `Mortgagee_Loan_Number__c` if it doesn't. Cheap. |
| `property.mortgagee.address.*` | **A — drop** | Address of the mortgagee — useful but no SF columns. Drop unless underwriting needs it. |

### Group 8 — Coverage extras (4 fields)

| Field | Recommended | Notes |
|---|---|---|
| `coverages[].perAccidentLimit` | **C — keep** | WC-specific. May matter if workers_compensation persistence ever lands. |
| `coverages[].perEmployeeLimit` | **C — keep** | Same. |
| `coverages[].policyLimit` | **C — keep** | Property-specific aggregate. |
| `coverages[].valuationMethod` | **A — drop** | `replacement_cost / actual_cash_value` — not currently consumed. |

---

## Summary disposition tally

| Option | Count | Comment |
|---|---|---|
| **A — drop from schema** | ~22 fields | Cleanest path. No SF change. Re-adds via a future PR if business needs them. |
| **B — wire up to existing or new SF columns** | ~10 fields | Mostly cheap (4 standard `Account` columns at ~2 lines each). DOT/MC numbers + standard fields are the easy wins. |
| **C — keep as forward-compat scaffolding** | ~6 fields | The two new policy arrays + 3 WC/property Coverage extras. |
| **Decision needed** | 1 (`business.yearsInBusiness`) | Check for `Account.Years_In_Business__c` first. |

---

## Suggested execution order

If/when this plan is approved:

1. **Quick wins (B — wire up existing standard `Account` columns)** — 1 PR, ~30 minutes:
   - `applyAccountFields`: write `business.annualRevenue → Account.AnnualRevenue`, `business.industryDescription → Account.Industry`, `business.website → Account.Website`, `business.dotNumber → Account.DOT_Number__c`, `business.mcNumber → Account.MC_Number__c`.
   - Also: project these back in `RI_AccountReadDTO.projectBusiness` and `RI_AccountReadDTO.fromRecord` so GET round-trips them.
   - Update permset entries.
   - Update `cap-sf-schema-mapping.md` to move these from "gap" to "persisted".

2. **Schema cleanup (A — drop unused fields)** — 1 PR, ~1 hour:
   - Remove from DTO: 22 fields across `BusinessDTO`, `AccountDTO`, `Driver`, `Vehicle`, `Property.Mortgagee`, `Coverage`.
   - Remove from `submission-api.yaml`.
   - Update `cap-api-picklists.md` and `cap-sf-schema-mapping.md`.
   - Tests: most will compile-fail on the removed fields; cut the references.
   - Note: this is a wire-contract change. Coordinate with any partner integrators (agency-height, etc.).

3. **Trucker persistence (B — new columns for CDL/GVWR/class)** — 1 PR per object, ~half-day each:
   - Add `Driver__c.License_Class__c`, `Vehicle__c.GVWR__c`, `Vehicle__c.Vehicle_Class__c`.
   - Wire the queueable writes.
   - Update permset.
   - Required only if trucker LOB intake is being formally supported.

4. **New child SObjects (B — for forward-compat arrays)** — 1 PR per array, ~half-day each:
   - `RI_Additional_Insured__c` (master-detail to Policy) for `policies[].additionalInsureds[]`.
   - `RI_Classification_Code__c` (master-detail to Policy) for `policies[].classificationCodes[]`.
   - Trigger only when business demand emerges. Until then, fields stay accepted-and-dropped per Option C.

5. **NAICS resolution** — 1 PR, ~half-day:
   - Resolve `business.industryCode` (NAICS code string) against `Business_NAICS_Code__c` lookup on Account.
   - Falls back to free-text on `Account.Industry` when no NAICS row matches.

---

## What's NOT in scope

- **`account.accountId` / `contacts[*].contactId` / `policies[*].policyId` etc.** (caller-supplied identity) — these are deliberately discarded per memory `feedback_cap_api_no_legacy_ids`. Not gaps; design choices.
- **Read-only enrichment fields** (`customerTier`, `vipAccount`, `policyTag`, etc.) — these are GET-only by design. Not part of POST input.
- **`quotedCarriers[]`** — read-only on GET, rejected on POST. Not a gap.

---

## Decision log (fill in when picking dispositions)

| Date | Group | Choice | Reviewer | PR / Commit |
|---|---|---|---|---|
| | | | | |
