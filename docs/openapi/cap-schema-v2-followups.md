# CAP Schema v2 — Open Follow-up Items

Tracking the work left after PR #234 (`feature/cap-submission-schema-v2`) merged into `release/qa-bijaya/1.0.0`. Item #1 (the merged PR) is intentionally excluded.

---

## Item 2 — Webhook HTTP Delivery — ✅ DONE (callback refactor, 2026-06-03)

Originally tracked as "no HTTP delivery yet for `Submission_Callback__c`". Resolved by the full callback refactor on `release/qa-bijaya/1.0.0` (commits `3f0f3e7f8` → `3bce40c94`). The legacy `Submission_Callback__c` table and the per-endpoint `CAP_Webhook_Endpoint__mdt` allowlist are gone; the new stack is generic and pluggable.

**Delivered:**
- `RI_Callback__c` SObject replaces `Submission_Callback__c`. Generic over parent type — the adapter (`RI_CallbackParentAdapter` impls registered in `RI_CallbackParentRegistry`) knows which lookup field to populate.
- `RI_CallbackService` orchestrates: `schedule(eventType, parentId, url)`, `enqueueForParent(parentId)`, `loadForParent(parentId)`. Stateless facade — no Submission-specific methods.
- `RI_CallbackEventHandler` interface + `RI_CallbackEventHandlerResolver` (CMT-backed lookup against `RI_Callback_Event_Handler__mdt`) dispatch to the per-event payload builder. Three handlers shipped: `RI_SubmissionCreateCallbackHandler`, `…Update…`, `…Delete…`.
- `RI_CallbackDispatcher` (Queueable + Callouts) delivers one row with the original retry semantics (1m → 5m → 30m → 2h → 12h, cap 5 attempts). Auth via Named Credentials resolved per source through `RI_Callback_Source_Routing__mdt` — partners with M2M OAuth or Bearer just point a CMT row at their NC.
- `RI_CallbackRetryScheduler` (Schedulable) sweeps `failed` rows whose `Next_Retry_At__c` is due. Scheduled as 4 jobs at :00/:15/:30/:45 for 15-min cadence (see `feedback_sf_schedule_minutes_no_lists`).
- Past-tense event types: `SUBMISSION.CREATED/UPDATED/DELETED` constants on `RI_CallbackEvents`. Both code and CMT rows are aligned.
- Call sites swapped: `RI_CapIngestService` (POST), `RI_CapPolicyQueueable.finalizeEnvelope` (terminal state), `RI_CapRestApi` (GET projection) all call `RI_CallbackService` now.

**Receiver-facing docs:** `webhook-receiver-guide.md` (rewritten for the new stack — URL-on-submission, no allowlist, NC-based auth, no HMAC header).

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

## Suggested Sequencing

| Order | Item | Why first |
|---|---|---|
| 1 | #5 `getAdminUser()` fix | Fastest win, removes the fragility that bit us today |
| 2 | #4 Real deploy to qastageb | Unblocks the team using the new schema |
| 3 | #3 Postman refresh | Helps callers / QA test against the new shape |
| 4 | #2 Webhook delivery | Largest scope; needs Remote Site vs Named Credential discussion before code |

---

## Related context (for future-me)

- Today's qastageb fixes that are **org-only** and need to be applied to other sandboxes before deploy:
  - Deleted ghost `Carrier Non Renewal` (spaces) value from `Carrier_Related_Risk__c` picklist
  - Re-added `Carrier_Non_Renewal` value and assigned to every Personal-Line `RecordType`
  - Assigned `RNG_System_Admin_Additional_Permissions` + `RNG_Bypass_Validations` to the user that `getAdminUser()` picks (Dilip Ale in qastageb)
- The Carrier_Related_Risk__c label change (`Carrier Non-Renewal` → `Carrier Non Renewal`) is in source via commit `593a64977` — automatic on deploy.
- The `Test.startTest()` loop-hoist fix in `RI_BlockedRestApi_TEST` lives on master via the merged bijaya PR; deployable as-is.
