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
`RI_CapCallbackService_TEST`, `RI_CapWebhookAllowlist_TEST`,
`RI_CapWebhookSignature_TEST`, `RI_CapWebhookPayloadBuilder_TEST`,
`RI_CapWebhookDispatcher_TEST`, `RI_CapWebhookRetryScheduler_TEST`.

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
# Webhook classes present (5 prod + 5 test = 10)
sf data query --target-org <org> --use-tooling-api -q \
  "SELECT COUNT() FROM ApexClass WHERE Name LIKE 'RI_CapWebhook%'"

# CMT object present
sf data query --target-org <org> --use-tooling-api -q \
  "SELECT QualifiedApiName FROM EntityDefinition WHERE QualifiedApiName='CAP_Webhook_Endpoint__mdt'"

# Legacy field gone (if destructive was applied)
sf data query --target-org <org> --use-tooling-api -q \
  "SELECT QualifiedApiName FROM FieldDefinition WHERE EntityDefinition.QualifiedApiName='Submission__c' AND QualifiedApiName='Submission_External_Id__c'"
# Expected: 0 rows
```

### 2. Schedule the retry sweeper (one-time per org)

Salesforce's `System.schedule` rejects ranges/lists in the seconds and
minutes fields, so 5-minute coverage requires 12 separate jobs.

```apex
// /tmp/schedule-cap-webhook-retry.apex — run with `sf apex run --file`
for (CronTrigger ct : [
    SELECT Id FROM CronTrigger WHERE CronJobDetail.Name LIKE 'CAP Webhook Retry%'
]) {
    System.abortJob(ct.Id);
}

for (Integer m : new List<Integer>{ 0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55 }) {
    String label = m < 10 ? '0' + m : String.valueOf(m);
    System.schedule(
        'CAP Webhook Retry ' + label,
        '0 ' + m + ' * * * ?',
        new RI_CapWebhookRetryScheduler()
    );
}
```

Verify:

```bash
sf data query --target-org <org> -q \
  "SELECT COUNT() FROM CronTrigger WHERE CronJobDetail.Name LIKE 'CAP Webhook Retry%' AND State='WAITING'"
# Expected: 12
```

### 3. Onboard webhook receivers (per partner)

For each partner:

1. Copy `force-app/main/submissionApi/customMetadata/CAP_Webhook_Endpoint.Example_Partner.md-meta.xml`,
   rename to `CAP_Webhook_Endpoint.<PartnerName>.md-meta.xml`, update
   `Hostname__c` and label. Leave `Active__c=false` and `Signing_Secret__c`
   blank in source.
2. Deploy:
   ```bash
   sf project deploy start \
       --source-dir force-app/main/submissionApi/customMetadata/CAP_Webhook_Endpoint.<PartnerName>.md-meta.xml \
       --target-org <org>
   ```
3. Inject the signing secret and activate (see
   `docs/openapi/webhook-receiver-guide.md` for the activation Apex
   template).
4. Verify:
   ```bash
   sf data query --target-org <org> -q \
     "SELECT DeveloperName, Hostname__c, Active__c FROM CAP_Webhook_Endpoint__mdt"
   ```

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
  "SELECT Status__c, HTTP_Status_Code__c, Attempt_Number__c, Error_Message__c FROM Submission_Callback__c ORDER BY CreatedDate DESC LIMIT 5"
```

Expected: at least one row, `Status__c='delivered'` if the receiver
returned 2xx, or `Status__c='failed'` with `Next_Retry_At__c` set if it
didn't.

### 5. First-24-hour monitoring

- [ ] The 12 CronTrigger rows for `CAP Webhook Retry %` stay
      in healthy `WAITING`/`COMPLETE` cycles, never `ERROR`.
- [ ] No `Submission_Callback__c` rows stuck at `Status__c='in_flight'`
      (legacy state — the dispatcher transitions straight to terminal).
- [ ] No spike in `Status__c='abandoned'` rows. Spikes signal either a
      receiver outage or a signing-secret mismatch.
- [ ] Apex Jobs page (Setup → Apex Jobs): no failures of
      `RI_CapWebhookDispatcher` or `RI_CapPolicyQueueable`.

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
