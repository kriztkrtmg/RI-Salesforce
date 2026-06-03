# CAP Schema-v2 — Deployment Checklist

Crystalized from the qastageb rollout on 2026-05-27/28. Use this when
deploying the CAP REST API stack to a new sandbox or to production.

Scope: the merged work in PRs #234 (initial schema-v2), #239 (response
symmetry + webhook delivery + Postman + manifest), and #241 (CMT row
template).

---

## Pre-deployment

### 1. Source readiness

- [ ] Target branch (usually `release/qa-bijaya/1.0.0` HEAD or its
      downstream) carries every CAP PR you need.
- [ ] CI is green on that branch.
- [ ] No uncommitted local changes leaking into your working tree
      (`git status` clean before you start).

### 2. Target org reconnaissance

Run these against the **target** org before touching anything.

#### Legacy field still required?

```bash
sf data query --target-org <org> --use-tooling-api -q \
  "SELECT QualifiedApiName, IsNillable FROM FieldDefinition WHERE EntityDefinition.QualifiedApiName='Submission__c' AND QualifiedApiName='Submission_External_Id__c'"
```

If the row comes back with `IsNillable=false`, the field is required and
**every Submission__c insert in the test suite will fail** until either
the field is removed or made nullable. Use `--pre-destructive-changes`
in the same deploy.

#### Managed-package versions

```apex
for (Publisher p : [
    SELECT NamespacePrefix, MajorVersion, MinorVersion
    FROM Publisher WHERE NamespacePrefix IN ('VRAS','VRNA')
]) {
    System.debug(p.NamespacePrefix + ' v' + p.MajorVersion + '.' + p.MinorVersion);
}
```

VRAS prior to v1.238 has the `AccountPaymentPreference` BeforeUpdate
NullPointerException that breaks the natural-key reuse path. If you're
on v1.237, plan to either upgrade VRAS first or skip the
`naturalKeyMatchReusesExistingAccount` test.

#### Test-admin user state

`RI_QuickCreateController_TEST.getAdminUser()` picks the
alphabetically-first active System Administrator. That user MUST have
both `RNG_System_Admin_Additional_Permissions` AND
`RNG_Bypass_Validations` assigned, or tests silently lose record
visibility ("Expected: 1, Actual: 0" cluster).

```bash
sf data query --target-org <org> -q \
  "SELECT Assignee.Name, PermissionSet.Name FROM PermissionSetAssignment WHERE Assignee.Profile.Name='System Administrator' AND PermissionSet.Name IN ('RNG_System_Admin_Additional_Permissions','RNG_Bypass_Validations') ORDER BY Assignee.Name"
```

#### Picklist RecordType coverage

The `Carrier_Non_Renewal` value on `VRNA__Policy__c.Carrier_Related_Risk__c`
must be assigned to **every active RecordType** that test inserts will
hit — not just Personal-Line. Default RecordType is usually a Commercial
Lines one (`Prospective_P_C` in qastageb), and tests don't override.

Verify in Setup → Object Manager → VRNA Policy → Record Types →
each RT → "Picklist Values Available for Editing" → confirm
`Carrier_Non_Renewal` is on the active side.

### 3. Test strategy

| If… | Use |
|-----|-----|
| Org-wide coverage ≥ 75% AND test user has both permsets AND picklists cover every RecordType | `--test-level RunLocalTests` (safest) |
| Org has known coverage gaps but CAP-touched classes are clean | `--test-level RunSpecifiedTests --tests <CAP test classes>` |
| Sandbox-only, you trust CI, want to ship now | `--test-level NoTestRun` (forbidden in prod) |

CAP test classes (as of 2026-05-29): `RI_AccountCrudRestApi_TEST`,
`RI_AccountPatchService_TEST`, `RI_AgencyCrudRestApi_TEST`,
`RI_BlockedRestApi_TEST`, `RI_CapApiValidator_TEST`,
`RI_CapDuplicateDetector_TEST`, `RI_CapErrorCode_TEST`,
`RI_CapExternalIdGenerator_TEST`, `RI_CapIngestService_TEST`,
`RI_CapPolicyDTO_TEST`, `RI_CapPolicyQueueable_TEST`, `RI_CapRestApi_TEST`,
`RI_CapValidationException_TEST`, `RI_ContactCrudRestApi_TEST`,
`RI_ContactPatchService_TEST`, `RI_PatchRestApi_TEST`,
`RI_PolicyCrudRestApi_TEST`, `RI_PolicyPatchService_TEST`,
`RI_PolicyReadDTO_TEST`, `RI_PolicyRelatedService_TEST`,
`RI_ProducerRestApi_TEST`, `RI_SubProducerRestApi_TEST`,
`RI_UserPermissionsRestApi_TEST`, `RI_CapUnderwritingService_TEST`,
`RI_CallbackService_TEST`, `RI_CallbackDispatcher_TEST`,
`RI_CallbackEventHandlerResolver_TEST`, `RI_CallbackHandlers_TEST`,
`RI_CallbackParentRegistry_TEST`, `RI_CallbackRetryScheduler_TEST`,
`RI_CallbackRouter_TEST`, `RI_SubmissionCallbackAdapter_TEST`.

### 4. Destructive payload

Source-tracked at `manifest/destructive-cap-cleanup/destructiveChanges.xml`.
Currently lists `Submission__c.Submission_External_Id__c` only — every
other field from the original 7-field plan was either already gone in
qastageb or is harmless to leave.

If the field is `required=true` in the target org, you MUST use
`--pre-destructive-changes` (not `--post-`). Otherwise forward deploy
fails on `REQUIRED_FIELD_MISSING` before the destructive runs.

Combined deploy needs both `--manifest` (forward) and
`--pre-destructive-changes` (destructive). Generate the forward
manifest first:

```bash
sf project generate manifest \
    --source-dir force-app/main/submissionApi \
    --name cap-forward-deploy \
    --output-dir /tmp
```

### 5. Validate first (mandatory for prod)

```bash
sf project deploy validate \
    --manifest /tmp/cap-forward-deploy.xml \
    --pre-destructive-changes manifest/destructive-cap-cleanup/destructiveChanges.xml \
    --target-org <org> \
    --test-level <chosen> \
    --wait 30
```

Must return 0 component errors AND 0 test errors. If validate fails on
org-state (picklist RecordType assignment, missing permset, VRAS NPE),
**fix the org first, then re-validate**. Don't bypass the gate on the
way to prod.

---

## Deployment

### Combined pre-destructive + forward (sandbox pattern)

```bash
sf project deploy start \
    --manifest /tmp/cap-forward-deploy.xml \
    --pre-destructive-changes manifest/destructive-cap-cleanup/destructiveChanges.xml \
    --target-org <org> \
    --test-level <chosen> \
    --ignore-conflicts \
    --wait 30
```

`--ignore-conflicts` is only safe in sandboxes that intentionally
diverge from source. Never in prod.

### Forward only (org already clean of legacy fields)

```bash
sf project deploy start \
    --source-dir force-app/main/submissionApi \
    --target-org <org> \
    --test-level <chosen> \
    --wait 30
```

### Hot signals during the deploy

- `numberComponentErrors > 0` → component issue, do not ignore
- `numberTestErrors > 0` → either fix tests or downgrade test level
- `status: Succeeded` + `success: true` → proceed to post-deploy

---

## Post-deployment

### 1. Verify schema landed

```bash
# Submission__c v2 fields present
sf data query --target-org <org> --use-tooling-api -q \
  "SELECT QualifiedApiName FROM FieldDefinition WHERE EntityDefinition.QualifiedApiName='Submission__c' ORDER BY QualifiedApiName"
```

Expected v2 fields: `Account__c`, `Agent_Code__c`, `Channel__c`,
`Natural_Key_Hash__c`, `Policy_Outcomes_JSON__c`,
`Raw_Payload_JSON__c`, `Remarks__c`, `Source__c`, `Status__c`,
`Submitted_At__c`, `Underwriting__c`.

```bash
# New callback stack present (generic dispatcher + scheduler + service)
sf data query --target-org <org> --use-tooling-api -q \
  "SELECT Name FROM ApexClass WHERE Name IN ('RI_CallbackService','RI_CallbackDispatcher','RI_CallbackRetryScheduler','RI_CallbackEventHandlerResolver') ORDER BY Name"
# Expected: 4 rows

# RI_Callback__c SObject present
sf data query --target-org <org> --use-tooling-api -q \
  "SELECT QualifiedApiName FROM EntityDefinition WHERE QualifiedApiName='RI_Callback__c'"

# Event-handler CMT rows seeded (past-tense)
sf data query --target-org <org> -q \
  "SELECT DeveloperName, Event_Type__c, Handler_Class__c, Active__c FROM RI_Callback_Event_Handler__mdt ORDER BY DeveloperName"
# Expected: Submission_Create / Update / Delete with Event_Type__c='SUBMISSION.CREATED' etc.

# Legacy stack gone (post-cleanup)
sf data query --target-org <org> --use-tooling-api -q \
  "SELECT Name FROM ApexClass WHERE Name LIKE 'RI_CapWebhook%' OR Name = 'RI_CapCallbackService'"
# Expected: 0 rows
sf data query --target-org <org> -q "SELECT COUNT(Id) FROM Submission_Callback__c LIMIT 1"
# Expected: ERROR "sObject type 'Submission_Callback__c' is not supported" (i.e. object deleted)
```

### 2. Schedule the retry sweeper (one-time per org)

Salesforce's `System.schedule` rejects ranges/lists in the seconds and
minutes fields, so 15-minute coverage requires 4 separate jobs. See
`feedback_sf_schedule_minutes_no_lists` memory for the underlying constraint.

```apex
// /tmp/schedule-cap-callback-retry.apex — run with `sf apex run --file`
for (CronTrigger ct : [
    SELECT Id FROM CronTrigger WHERE CronJobDetail.Name LIKE 'CAP Callback Retry%'
]) {
    System.abortJob(ct.Id);
}

for (Integer m : new List<Integer>{ 0, 15, 30, 45 }) {
    String label = m < 10 ? '0' + m : String.valueOf(m);
    System.schedule(
        'CAP Callback Retry ' + label,
        '0 ' + m + ' * * * ?',
        new RI_CallbackRetryScheduler()
    );
}
```

Verify:

```bash
sf data query --target-org <org> -q \
  "SELECT COUNT() FROM CronTrigger WHERE CronJobDetail.Name LIKE 'CAP Callback Retry%' AND State='WAITING'"
# Expected: 4
```

### 3. Onboard a callback receiver (per partner)

Receivers no longer require a per-partner allowlist row — the partner just
sends their URL on the submission (`submission.callbackUrl`). What an admin
configures is the **authentication path**:

1. Create a Named Credential in Setup that contains the partner's auth
   config (OAuth client-credentials, Bearer, Basic, etc.) and base URL.
2. Add an `RI_Callback_Source_Routing__mdt` row mapping the partner's
   source identifier to that NC:
   ```xml
   <Source__c>partner_xyz</Source__c>
   <Named_Credential__c>Partner_XYZ_Callback</Named_Credential__c>
   <Active__c>true</Active__c>
   ```
3. Deploy the CMT row:
   ```bash
   sf project deploy start \
       --source-dir force-app/main/submissionApi/customMetadata/RI_Callback_Source_Routing.<PartnerName>.md-meta.xml \
       --target-org <org>
   ```
4. Verify:
   ```bash
   sf data query --target-org <org> -q \
     "SELECT Source__c, Named_Credential__c, Active__c FROM RI_Callback_Source_Routing__mdt"
   ```

If a partner doesn't need outbound auth (e.g. they sign their own incoming
requests on the receiver side), skip steps 1-2 entirely — the dispatcher
falls through to a direct URL POST when no NC matches.

### 4. Smoke test the full chain

```bash
curl -X POST "<orgUrl>/services/apexrest/api/v2/cap" \
  -H "Authorization: Bearer <accessToken>" \
  -H "Content-Type: application/json" \
  -d '{
    "submission": {
      "source": "smoke",
      "agentCode": "AGT-001",
      "callbackUrl": "https://<registered-hostname>/cap"
    },
    "account": {
      "type": "individual",
      "firstName": "Smoke", "lastName": "Test",
      "email": "smoke@example.com",
      "phone": "5550000000",
      "mailingAddress": {
        "street": "1 Smoke St", "city": "Denver", "state": "CO",
        "postalCode": "80202", "country": "US"
      }
    },
    "contacts": [{
      "firstName": "Smoke", "lastName": "Test",
      "email": "smoke@example.com",
      "isPrimary": true, "role": "primary_insured"
    }],
    "policies": [{
      "lineOfBusiness": "personal_auto",
      "department": "personal",
      "effectiveDate": "2026-06-01",
      "expirationDate": "2027-06-01",
      "riskAddress": {
        "street": "1 Smoke St", "city": "Denver", "state": "CO",
        "postalCode": "80202", "country": "US"
      },
      "carrier": { "code": "PROG" },
      "premium": { "annual": 1200.0, "currency": "USD" },
      "billing": { "frequency": "monthly", "type": "direct_bill" }
    }]
  }'
```

After response, give it ~30 seconds, then:

```bash
sf data query --target-org <org> -q \
  "SELECT Name, Event_Type__c, Status__c, HTTP_Status_Code__c, Attempt_Number__c, Error_Message__c FROM RI_Callback__c ORDER BY CreatedDate DESC LIMIT 5"
```

Expected: at least one row with `Event_Type__c='SUBMISSION.CREATED'`,
`Status__c='delivered'` if the receiver returned 2xx, or `Status__c='failed'`
with `Next_Retry_At__c` set if it didn't.

### 5. First-24-hour monitoring

- [ ] The 4 CronTrigger rows for `CAP Callback Retry %` stay in healthy
      `WAITING`/`COMPLETE` cycles, never `ERROR`.
- [ ] No `RI_Callback__c` rows stuck at `Status__c='pending'` for longer
      than a single dispatcher pass — the Queueable transitions straight
      to a terminal state on each attempt.
- [ ] No spike in `Status__c='abandoned'` rows. Spikes usually signal a
      receiver outage or an expired Named Credential.
- [ ] Apex Jobs page (Setup → Apex Jobs): no failures of
      `RI_CallbackDispatcher` or `RI_CapPolicyQueueable`.

---

## Rollback

| Action | Reversible? | How |
|--------|-------------|-----|
| Forward code deploy | Yes | Re-deploy the prior commit's `force-app/main/submissionApi/` |
| Pre-destructive field deletion | **No** | Data is gone. Restore from sandbox backup, or recreate the field + accept the data loss. |
| CMT row creation | Yes | Run activation Apex with `Active__c=false`, or delete the file and redeploy |
| Scheduled cron jobs | Yes | `System.abortJob(<id>)` for each, or query + iterate as in §2 above |
| Signing-secret rotation | Yes | Re-run activation Apex with new secret; in-flight retries use the OLD secret until they finish |

Plan rollback BEFORE you deploy to prod. If pre-destructive is in play,
have a sandbox-backup confirmation in hand.

---

## Known per-environment landmines

These are org-state quirks uncovered in qastageb on 2026-05-27. Audit
for them in any new target org and fix BEFORE running validate with
tests:

- `Carrier_Non_Renewal` value missing from CL-side Policy RecordTypes
- Test-admin user missing `RNG_Bypass_Validations`
- VRAS v1.237 NPE in `AccountPaymentPreference` BeforeUpdate
- Org-wide coverage below 75% (forces `RunSpecifiedTests` or
  `NoTestRun`)

Tracked in `docs/openapi/cap-schema-v2-followups.md` (Item #6).

---

## See also

- `docs/openapi/webhook-receiver-guide.md` — receiver-side: signature
  verification, retry semantics, endpoint registration runbook.
- `docs/openapi/cap-schema-v2-followups.md` — open items and known
  org-state divergences.
- `docs/openapi/cap-qastageb-cleanup-plan.md` — the specific plan that
  drove the 2026-05-27 deploy; useful as a worked example.
- `manifest/destructive-cap-cleanup/` — source-tracked destructive
  manifest.
