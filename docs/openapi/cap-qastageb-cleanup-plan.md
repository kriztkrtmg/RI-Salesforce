# CAP API v2 — qastageb Cleanup & Refactor Plan

**Target org:** `qastageb` (`renegadeinsurancellc--qastageb`)
**Source of truth:** `release/qa-bijaya/1.0.0` HEAD (`db9998ea4`)
**Generated:** 2026-05-27
**Supersedes:** Item #4 in `cap-schema-v2-followups.md` (which assumed 7 fields would need deletion; org describe shows only 1 remains).

> **Post-cleanup note (2026-06-03):** This plan covers the *gap-closure* deploy only — the schema-v2 forward fields and one stale `Submission__c` column. References below to `Submission_Callback__c` reflect its state at the time of writing (still alive). It was subsequently dropped on 2026-06-03 as part of the callback refactor (`0Af7z00000uLlrhCAC`); see `cap-callback-refactor-plan.md`. When applying this plan to a sibling sandbox, treat the `Submission_Callback__c` field-add rows below as no-ops — the object no longer exists.

---

## TL;DR

| Action | Count | Object(s) |
|---|---|---|
| Fields to **delete** from qastageb (legacy) | **1** | `Submission__c.Submission_External_Id__c` |
| Fields to **deploy / add** to qastageb (forward) | **52** | `Submission__c` (+11), `Submission_Callback__c` (+9), `RI_Beneficiary__c` (+8), `RI_Coverage__c` (+15), `RI_Location__c` (+17), `Underwriting_Attribute__c` (+1), `Underwriting_Disclosure__c` (+1) |
| Fields requiring **investigation** before action | **4** | `VRNA__Policy__c` on-disk-but-missing fields (`lob__c`, `RecordTypeDeveloperName__c`, `RI_Prior_Expired_Policy_Status__c`, `Owner_Primary_Producer_Same__c`) — also deployment gaps, not deletions. (`Policy_Details_JSON__c` and `Submission_Id__c` were removed from source on 2026-05-27 — see note below.) |
| "Stale" entries on `Account` / `Contact` / `VRNA__Policy__c` that look unfamiliar | 405 total | **All managed-package fields** (`VRNA__`, `VRAS__`, `AcctSeed__`, `TwilioSF__`, `rcsfl__`). **Out of scope — cannot be deleted by source deploy.** |

The pre-merge fear ("7 orphan fields") has mostly self-resolved — a prior partial cleanup already removed 6 of them. **Only `Submission_External_Id__c` actually remains in qastageb.** The staged `/tmp/predestructive/destructiveChanges.xml` will succeed for 1 of 7 members and error on the other 6 — see "Destructive manifest reconciliation" below.

---

## 1. What's actually in qastageb vs the codebase

Diff captured 2026-05-27 via `sf sobject describe --target-org qastageb` for every CAP-touched SObject.

### 1a. CAP-introduced objects (`force-app/main/submissionApi/objects/`)

| Object | On-disk custom fields | In-org custom fields | Stale (org-only) | Missing (disk-only, needs deploy) |
|---|---|---|---|---|
| `Submission__c` | 11 | 1 | `Submission_External_Id__c` | 11 — Account__c, Agent_Code__c, Channel__c, Natural_Key_Hash__c, Policy_Outcomes_JSON__c, Raw_Payload_JSON__c, Remarks__c, Source__c, Status__c, Submitted_At__c, Underwriting__c |
| `Submission_Callback__c` | 11 | 2 | _none_ | 9 — Attempt_Number__c, Delivered_At__c, Error_Message__c, HTTP_Status_Code__c, Last_Attempted_At__c, Next_Retry_At__c, Request_Payload__c, Response_Body__c, Status__c |
| `RI_Beneficiary__c` | 8 | 1 | _none_ | 7 — Date_of_Birth__c, First/Middle/Last_Name__c, Percentage__c, Relationship__c, Type__c |
| `RI_Coverage__c` | 16 | 2 | _none_ | 14 — Aggregate/Daily/Per_*_Limit, Limit__c, Deductible*, Face_Amount__c, Applies_To__c, Coverage_Code__c, Max_Days__c, Percent_Of_A__c, Waiting_Period_Days__c |
| `RI_Location__c` | 17 | 1 | _none_ | 16 — address fields, Building_*__c, BPP_Limit__c, Construction_Type__c, Is_Primary__c, Occupancy_Type__c, Roof_Year__c, Square_Feet__c, Sprinkler/Alarm_System__c, Year_Built__c |
| `Underwriting_Attribute__c` | 3 | 2 | _none_ | 1 — Attribute_Value__c |
| `Underwriting_Disclosure__c` | 1 | 0 | _none_ | 1 — Account__c |

**Net:** 1 stale field to delete, 49 fields to deploy forward.

> **Update (2026-05-27):** The three `Legacy_*Id__c` external-id columns on the CAP child objects (`RI_Coverage__c.Legacy_CoverageId__c`, `RI_Location__c.Legacy_LocationId__c`, `RI_Beneficiary__c.Legacy_BeneficiaryId__c`) were also removed from source — they were author-introduced for idempotent upsert but the user opted to keep all caller-supplied IDs out of the persistence layer entirely. The CAP queueable plain-inserts these children; `RI_PolicyPatchService.upsertCoverages` now uses atomic delete-then-insert replace semantics for coverages. The fields are listed in `manifest/destructive-cap-cleanup/destructiveChanges.xml` for any sandbox that already received them via prior deploys.

### 1b. Reused parent objects (`VRNA__Policy__c`, `Account`, `Contact`)

Apparent "stale" counts are large but **dominated by managed-package fields** that source deploy cannot delete:

| Object | "In org but not on disk" total | Of which managed package (untouchable) | Of which truly RI-owned (worth examining) |
|---|---|---|---|
| `VRNA__Policy__c` | 195 | 195 (all `VRNA__`, `VRAS__`, plus `Is_Account_And_Policy_Owner_Equal__c`, `Legacy_Policy_ID__c`, `Policy_18_Digit_SF_ID__c`) | **0** RI-owned CAP-introduced fields are stale |
| `Account` | 178 | 178 (all `VRNA__`, `VRAS__`, `AcctSeed__`, plus `Account_18_Digit_SF_ID__c`, `Legacy_Account_ID__c`, `Phone_Outage_Notification_Sent__c`) | **0** |
| `Contact` | 32 | 32 (all `VRNA__`, `AcctSeed__`, `TwilioSF__`, `rcsfl__`, plus `Gender__c`, `Marital_Status__c`, `Legacy_Contact_ID__c`) | **0** |

The unprefixed `Legacy_*_ID__c` and `*_18_Digit_SF_ID__c` fields are RI-owned but **intentionally kept** (referenced by integration code / legacy data load paths — see memory `feedback_cap_api_no_legacy_ids` for why we ignore them on the CAP _contract_ but retain them as columns).

**Conclusion: no further deletions on Policy/Account/Contact for CAP cleanup.**

### 1c. Other CAP-touched child objects

| Object | Status |
|---|---|
| `Driver__c` | ✅ Disk == org (34 custom fields, identical sets) |
| `Vehicle__c` | ✅ Disk == org (74 custom fields, identical sets) |
| `Property__c` | ✅ Disk == org (118 custom fields, identical sets) |
| `Proposed_Carrier__c` | ✅ Disk == org (11 custom fields, identical sets) |

No action needed for these.

---

## 2. Destructive manifest reconciliation

The staged `/tmp/predestructive/destructiveChanges.xml` lists 7 fields:

| Listed | Exists in qastageb? | Action |
|---|---|---|
| `Submission__c.API_Version__c` | ❌ Already gone | Remove from manifest |
| `Submission__c.Cached_Replay_At__c` | ❌ Already gone | Remove from manifest |
| `Submission__c.Canonical_Envelope_JSON__c` | ❌ Already gone | Remove from manifest |
| `Submission__c.Duplicate_Summary_JSON__c` | ❌ Already gone | Remove from manifest |
| `Submission__c.Ingest_Status__c` | ❌ Already gone | Remove from manifest |
| `Submission__c.Primary_Contact__c` | ❌ Already gone | Remove from manifest |
| `Submission__c.Submission_External_Id__c` | ✅ Still present | Keep — this is the only real deletion |

Recommended replacement manifest (commit-tracked under `manifest/`, not `/tmp/`):

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Package xmlns="http://soap.sforce.com/2006/04/metadata">
    <types>
        <members>Submission__c.Submission_External_Id__c</members>
        <name>CustomField</name>
    </types>
    <version>59.0</version>
</Package>
```

> **Note on naming:** v2 introduces `Submission__c.Submission_Id__c` (envelope external id) as the replacement for the old `Submission_External_Id__c`. The two are distinct API names — deleting `Submission_External_Id__c` does not affect the new `Submission_Id__c`.
>
> **Update (2026-05-27):** The previously-planned `VRNA__Policy__c.Submission_Id__c` and `VRNA__Policy__c.Policy_Details_JSON__c` forward-adds were **removed from source** instead of deployed. Policy ↔ Submission linkage is now severed; LOB sub-trees (`lifeInsured`, `workersComp`, `umbrella`, `truckingOperations`, `mortgagee`, `generalLiability`) are accepted on the wire but no longer persisted. See `RI_CapPolicyQueueable.cls`, `RI_PolicyReadDTO.cls`, `RI_PolicyApiService.cls` for the cut.

---

## 3. Pre-deletion checks for `Submission_External_Id__c`

Run before deploy:

1. **Code reference scan** — already done; **0 references** in `force-app/main/`:
   ```bash
   grep -rn "Submission_External_Id__c" force-app/ docs/  # expect 0 in code; only this plan doc
   ```
2. **Data volume** — followups doc noted ~273 records on `Submission__c` in qastageb. Confirm and decide retention:
   ```bash
   sf data query --query "SELECT COUNT() FROM Submission__c" --target-org qastageb
   sf data query --query "SELECT COUNT() FROM Submission__c WHERE Submission_External_Id__c != null" --target-org qastageb
   ```
   If non-null count > 0, **export those rows to CSV first** (`sf data query --result-format csv`) before destructive deploy — once the column is dropped the values are unrecoverable.
3. **Formula / reference scan** — describe the field to confirm no formulas, validation rules, flows, reports, or list views reference it:
   ```bash
   sf data query --use-tooling-api \
     --query "SELECT MetadataComponentType, MetadataComponentName FROM MetadataComponentDependency \
              WHERE RefMetadataComponentName = 'Submission_External_Id__c'" \
     --target-org qastageb
   ```
4. **External id role** — `Submission_External_Id__c` is/was an `externalId unique` column; confirm no inbound integration is still POSTing using it as the upsert key. Check:
   - Postman collections in `force-app/main/submissionApi/postman/`
   - Any inbound webhooks / Connected Apps in qastageb pointing at the old endpoint

---

## 4. Deployment plan

Three deploys, ordered. Each gated by the previous succeeding.

### Step 1 — Forward deploy (additive): 52 new fields + classes

Push the merged `release/qa-bijaya/1.0.0` source to qastageb. This adds the v2 schema and v2 Apex.

```bash
sf project deploy validate \
    --source-dir force-app/main/submissionApi \
    --target-org qastageb \
    --test-level RunLocalTests \
    --wait 30
```

If validation is clean:

```bash
sf project deploy start \
    --source-dir force-app/main/submissionApi \
    --target-org qastageb \
    --test-level RunLocalTests \
    --wait 30
```

**Why additive first:** if any v2 code path references `Submission_External_Id__c` (it doesn't, but in case of cherry-pick miss), deploying additively first lets us catch compilation errors without losing data.

### Step 2 — Destructive deploy: drop `Submission_External_Id__c`

Create `manifest/destructive-cap-cleanup/` (commit-tracked, replaces the `/tmp/predestructive/` hack):

- `manifest/destructive-cap-cleanup/package.xml` — empty payload package
- `manifest/destructive-cap-cleanup/destructiveChanges.xml` — the 1-field manifest above

```bash
sf project deploy start \
    --manifest manifest/destructive-cap-cleanup/package.xml \
    --post-destructive-changes manifest/destructive-cap-cleanup/destructiveChanges.xml \
    --target-org qastageb \
    --test-level NoTestRun \
    --wait 30
```

### Step 3 — Smoke verification

```bash
# 1. Field is gone
sf sobject describe --sobject Submission__c --target-org qastageb \
   | grep -i Submission_External_Id__c || echo "✓ field removed"

# 2. New field is present and writable
sf sobject describe --sobject Submission__c --target-org qastageb \
   | grep -i Submission_Id__c && echo "✓ Submission_Id__c live"

# 3. Round-trip a sample envelope
sf apex run --target-org qastageb --file scripts/cap-smoke.apex
# (or POST a Postman collection request against the qastageb endpoint)
```

---

## 5. Rollback plan

| Failure point | Rollback |
|---|---|
| Step 1 validation fails | No state change — investigate the failure (likely picklist or permset conflict from today's manual org fixes per followups Item 4 "Related context"). |
| Step 1 deploy fails mid-way | Salesforce auto-rolls back component-level. Re-run validation, fix, retry. |
| Step 2 destructive fails because field has a stray reference | Add the offending metadata to a separate destructive package OR keep the field (delete is optional — the field would simply be orphaned, not harmful). |
| Step 2 destructive succeeds but data was needed | Restore from the Step 3 pre-check CSV export (the only reason we exported it). Field cannot be re-created via the same API name without a permset/profile cleanup first — leaving it dropped is usually safer than racing to recreate. |

---

## 6. After this plan: other orgs

Once qastageb is clean, the same operation likely needs running against:

- `orion` — production-shaped sandbox; check first
- `qastagem` / `qastaged` — confirm parity
- `cosmosqa` — confirm parity
- `valorg2` / `valorg3` / `valorg4` — validation orgs, lower priority
- Production — **not** in scope for this plan; production deploy is a separate change-management event

Run the same describe-diff (Section 1) against each before scheduling.

---

## 7. Out of scope (explicit)

- **Managed-package field deletions** (`VRNA__*`, `VRAS__*`, `AcctSeed__*`, `TwilioSF__*`, `rcsfl__*`): owned by their packages, not deletable by source deploy.
- **`Legacy_*_ID__c` and `*_18_Digit_SF_ID__c` columns on Account/Policy/Contact**: intentionally retained per memory `feedback_cap_api_no_legacy_ids` — kept as data columns; just absent from the public CAP API contract.
- **The `business.yearsInBusiness`, `vehicles[].gvwr`, etc. write-side gaps** documented in `cap-sf-schema-mapping.md` § "What's currently a gap" — those are *schema additions*, not deletions, and tracked separately.
- **Standard fields showing as "on disk but not in org"** (e.g., `Account.Phone`, `Contact.Email`, `Account.BillingAddress`, `ParentId`): these are standard SObject fields. They exist in every org but the describe filter only counted custom (`__c`) — false positives in this report.
- **Webhook delivery (`Submission_Callback__c` HTTP execution)**: separate work item (`cap-schema-v2-followups.md` Item 2).

---

## 8. Quick-reference appendix

### Codebase truth (read these in order)

1. `docs/openapi/submission-api.yaml` — wire schema
2. `docs/openapi/cap-sf-schema-mapping.md` — JSON → SObject field map
3. `docs/openapi/cap-api-picklists.md` — picklist enum reference
4. `docs/openapi/department-lob-matrix.md` — dept × LOB validator rules
5. `force-app/main/submissionApi/classes/RI_CapIngestService.cls` — envelope write
6. `force-app/main/submissionApi/classes/RI_CapPolicyQueueable.cls` — policy + children write

### Commands used to build this plan (reproducible)

```bash
# 1. Dump describe for every CAP-touched SObject from qastageb
for obj in Submission__c Submission_Callback__c RI_Beneficiary__c RI_Coverage__c \
           RI_Location__c Underwriting_Attribute__c Underwriting_Disclosure__c \
           VRNA__Policy__c Driver__c Vehicle__c Property__c Proposed_Carrier__c \
           Account Contact; do
  sf sobject describe --sobject "$obj" --target-org qastageb --json \
    > /tmp/capdescribe/$obj.json 2>/dev/null
done

# 2. Diff against on-disk field meta (see Section 1 diff script in the original session)
```
