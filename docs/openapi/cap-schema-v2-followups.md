# CAP Schema v2 — Open Follow-up Items

Tracking the work left after PR #234 (`feature/cap-submission-schema-v2`) merged into `release/qa-bijaya/1.0.0`. Item #1 (the merged PR) is intentionally excluded.

---

## Item 2 — Webhook HTTP Delivery for `Submission_Callback__c`

**Current state:** `RI_CapCallbackService.schedulePending()` writes a row with `Status__c = 'pending'`. Nothing fires the HTTP POST.

**Goal:** Deliver the callback to `URL__c` when the submission completes processing, with retry semantics.

### Design
- **Trigger point:** when `Submission__c.Status__c` flips to `completed`/`partial`/`failed` (from `processing`). Most natural insertion point: end of `RI_CapPolicyQueueable.finalizeEnvelope()`.
- **Async pattern:** `Queueable` (with `Database.AllowsCallouts`) — one Queueable per `Submission_Callback__c` row.
- **Retry strategy:** failures schedule a future retry via `System.scheduleBatch` or `Schedulable` setting `Next_Retry_At__c`. Cap at N attempts with exponential backoff (1m → 5m → 30m → 2h → 12h).

### Subtasks
1. `RI_CapCallbackDispatcher` (new Queueable + Callout) — reads one Submission_Callback__c, POSTs to URL__c, updates Status/HTTP_Status_Code/Response_Body/Delivered_At/Error_Message
2. `RI_CapCallbackPayloadBuilder` (new) — assembles the JSON payload (submissionId, status, accountId, contactIds, policyOutcomes, etc.)
3. Fire from `finalizeEnvelope()` — enqueue dispatcher when status transitions away from `processing`
4. `RI_CapCallbackRetryScheduler` (new Schedulable) — scans rows with `Next_Retry_At__c <= NOW() AND Status__c = 'failed'`, re-enqueues
5. Remote Site Setting or Named Credential — discuss with security first
6. Tests — happy path, 4xx response, 5xx response, timeout, retry-cap reached
7. OpenAPI/docs — document expected payload shape callers will receive

**Estimate:** 1–2 days. Biggest risk: dynamic outbound URL needs Remote Site Setting or Named Credential trust.

---

## Item 3 — Postman Collection Refresh

**Current state:** `RenegadeSubmissionApi.postman_collection.json` example bodies are stale (v1 shape: `submissionId`, `Channel__c` picklist values, no `underwriting`/`callbackUrl`).

### Subtasks
1. Audit the collection — list every request, identify CAP-schema-v2 ones
2. Rewrite request bodies for `POST /api/v2/cap`:
   - Remove `submission.submissionId`
   - Use new `Channel__c` / `Source__c` as free-form text values
   - Add `underwriting` block example
   - Add `callbackUrl` inside `submission`
   - Add `recordType`, `isActive` on policies
   - Use `trucker` LOB / `trucking` department in trucking example
3. Add new request: `PATCH /api/v2/cap/submissions/{salesforceId}` — body with `status` + `remarks`
4. Update expected response examples — `submissionId` is SF Id, response keys are `status`/`idempotent` (not `ingestStatus`/`cached`)
5. Refresh `CAP_VerificationTests.postman_collection.json` with the same shape

**Estimate:** 2–4 hours of careful JSON editing.

---

## Item 4 — Real Deploy to qastageb

**Current state:** Schema v2 merged to bijaya, but qastageb still has the pre-merge code + the 7 orphaned `Submission__c` fields the destructive XML targets.

### Subtasks
1. Final validate — `sf project deploy validate --target-org qastageb --manifest ... --post-destructive-changes ...` against merged bijaya HEAD; confirm 0 component errors + 0 test errors
2. Open a deploy window — coordinate with the team, since destructive removes 273 records from `Submission__c`
3. Real deploy — same command without `validate`, with the post-destructive XML
4. Smoke test — POST a sample envelope, verify the new schema accepts it and returns SF Id as `submissionId`
5. Decommission — once stable, remove the `/tmp/predestructive/destructiveChanges.xml` workaround from process docs

**Estimate:** ~1 hour wall-clock. Schedule for a low-traffic window.

### Predestructive payload (reference)
The 7 fields to remove via `--post-destructive-changes`:
- `Submission__c.API_Version__c`
- `Submission__c.Cached_Replay_At__c`
- `Submission__c.Canonical_Envelope_JSON__c`
- `Submission__c.Duplicate_Summary_JSON__c`
- `Submission__c.Ingest_Status__c`
- `Submission__c.Primary_Contact__c`
- `Submission__c.Submission_External_Id__c`

---

## Item 5 — `getAdminUser()` Robustness

**Current state:** `RI_QuickCreateController_TEST.getAdminUser()` queries `WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1` — picks an arbitrary org user. Whichever user comes back must have `RNG_System_Admin_Additional_Permissions` + `RNG_Bypass_Validations` assigned, or the tests fail.

**Goal:** Self-sufficient tests — create a fresh user with the needed permsets so tests don't depend on org configuration.

### Subtasks
1. Audit usage — find every callsite of `getAdminUser()` (likely only `RI_QuickCreateController_TEST`)
2. Refactor `getAdminUser()` to:
   ```apex
   private static User getAdminUser() {
       return RI_TestUtility.createAdminUser();
   }
   ```
3. Verify `RI_TestUtility.createAdminUser()` assigns both permsets (confirmed during the May 27 session)
4. Run affected tests
5. Commit + push as a small isolated PR — `fix(quickCreate): use fresh test user in QuickCreate tests`

**Estimate:** 30 minutes. Low-risk, isolated.

---

## Item 6 — qastageb org-state cleanup (uncovered by 2026-05-27 deploy validate)

The schema-v2 code deployed cleanly to qastageb on 2026-05-27 (deploy `0Af7z00000uJH9mCAG`, NoTestRun), but a prior test-running validate surfaced three org-config issues that block CAP-test suites locally. Code is fine in CI — these are qastageb-only and need admin work.

### 6a. Test user (`Dilip Ale`, 0057z00000Z9hmLAAR) missing a permset

Manifest: `RI_QuickCreateController_TEST.getAdminUser()` picks the first active System Administrator alphabetically — that's Dilip in qastageb. Current state: only `RNG_System_Admin_Additional_Permissions` is assigned.

**Fix:** also assign `RNG_Bypass_Validations`. Until that lands, validation rules silently reject test inserts, leading to the "Expected: 1, Actual: 0" cluster (14 tests in the May 27 validate).

Permanent fix: item #5 in this doc (refactor `getAdminUser()` to create a fresh user).

### 6b. `Carrier_Non_Renewal` not on Commercial-Lines RecordTypes

`VRNA__Policy__c.Carrier_Related_Risk__c` has `Carrier_Non_Renewal` active globally, but the May 27 admin work only assigned it to **Personal-Line** RecordTypes. The default RecordType for new policies (and what the test admin user inherits) is `Prospective_P_C` (Commercial Lines) — which doesn't have the value.

**Fix:** assign `Carrier_Non_Renewal` to every active VRNA__Policy__c RecordType (or at minimum to `Prospective_P_C`, `Written_P_and_C`, `Remarket_P_C`, etc.). The 2 `RI_PolicyReadDTO_TEST` failures (`previousTermCarrierNonRenewedTraversesPriorPolicy`, `carrierNonRenewalDerivedFromFlagMembership`) will then clear.

### 6c. VRAS v1.237 NullPointerException in `AccountPaymentPreference` BeforeUpdate

When CAP ingest runs `naturalKeyMatchReusesExistingAccount` against an existing Account in qastageb, VRAS's BeforeUpdate trigger dereferences a null object. Pure managed-package code, not ours.

**Possible fixes (need product/admin call):**
- Upgrade Veruna package (latest is past 1.237)
- Open a ticket with Veruna support
- If the failure is data-shaped, identify which field on the involved Account row is null and backfill

Until then, that one ingest test fails in qastageb regardless of any CAP code changes.

### 6d. (Optional) Decommission legacy `Submission__c` fields

Per the org describe, qastageb still carries `Ingest_Status__c` and `Primary_Contact__c` on `Submission__c`. The schema-v2 code doesn't reference them — they're harmless clutter but worth removing for hygiene.

**Fix:** add them to `manifest/destructive-cap-cleanup/destructiveChanges.xml` in a follow-up cleanup deploy.

---

## Suggested Sequencing

Updated after the 2026-05-27 work session:

| Order | Item | Status |
|---|---|---|
| ~~1~~ | ~~#4 Real deploy to qastageb~~ | ✅ **Done** — deploy `0Af7z00000uJH9mCAG`, schema-v2 + destructive landed |
| ~~2~~ | ~~#3 Postman refresh~~ | ✅ **Done** — PR #239 (`feature/cap-response-symmetry-and-webhook`) |
| ~~3~~ | ~~#2 Webhook delivery~~ | ✅ **Code done** in PR #239; per-env enablement (CMT rows + scheduler cron) still pending |
| 1 | #6 qastageb org-state | **Admin work**, blocks CAP test suite runs in qastageb |
| 2 | #5 `getAdminUser()` fix | 30-min code change, removes the fragility item #6a points at |
| 3 | Per-env webhook enablement | After PR #239 merges + deploys: create `CAP_Webhook_Endpoint__mdt` rows, schedule retry job |

---

## Related context (for future-me)

- Today's qastageb fixes that are **org-only** and need to be applied to other sandboxes before deploy:
  - Deleted ghost `Carrier Non Renewal` (spaces) value from `Carrier_Related_Risk__c` picklist
  - Re-added `Carrier_Non_Renewal` value and assigned to every Personal-Line `RecordType`
  - Assigned `RNG_System_Admin_Additional_Permissions` + `RNG_Bypass_Validations` to the user that `getAdminUser()` picks (Dilip Ale in qastageb)
- The Carrier_Related_Risk__c label change (`Carrier Non-Renewal` → `Carrier Non Renewal`) is in source via commit `593a64977` — automatic on deploy.
- The `Test.startTest()` loop-hoist fix in `RI_BlockedRestApi_TEST` lives on master via the merged bijaya PR; deployable as-is.
