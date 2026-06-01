# CAP cleanup — destructive deploy preflight & runbook

When the CAP-cleanup commits on `release/qa-bijaya/1.0.0` are merged forward to other orgs, run the preflight below **for each target org** to decide whether (and what subset) to deploy via `destructiveChanges.xml`.

## What this manifest removes

Six legacy/CAP-introduced fields, all retired across commits `f6efc8339` and `7ba6739ec`:

| Member | Origin | Why removed |
|---|---|---|
| `Submission__c.Submission_External_Id__c` | v1 envelope external id | Replaced by SF Id as the public identifier (schema v2). |
| `VRNA__Policy__c.Policy_Details_JSON__c` | CAP-introduced JSON sidecar | LOB sub-trees no longer persisted; column made the codebase carry an anti-pattern. |
| `VRNA__Policy__c.Submission_Id__c` | CAP-introduced text grouper | Policy↔Submission linkage severed; reverse direction kept via `Submission__c.Policy_Outcomes_JSON__c`. |
| `RI_Coverage__c.Legacy_CoverageId__c` | CAP-introduced external id | CAP API uses SF Id exclusively; PATCH coverages refactored to atomic delete-then-insert. |
| `RI_Location__c.Legacy_LocationId__c` | CAP-introduced external id | Same — SF Id only. |
| `RI_Beneficiary__c.Legacy_BeneficiaryId__c` | CAP-introduced external id | Same. |

## Why a preflight is required

Salesforce **fails a destructive deploy** when a listed `<members>` value does not exist on the target. If a target org never received some of these fields (because the source commits that added them were never deployed there), listing them in the destructive payload makes the entire run error out.

The preflight produces a **trimmed manifest** with only the members that actually exist on the target.

## Preflight check

Run this against the target org alias (replace `<ALIAS>`):

```bash
for obj_field in \
  "Submission__c:Submission_External_Id__c" \
  "VRNA__Policy__c:Policy_Details_JSON__c" \
  "VRNA__Policy__c:Submission_Id__c" \
  "RI_Coverage__c:Legacy_CoverageId__c" \
  "RI_Location__c:Legacy_LocationId__c" \
  "RI_Beneficiary__c:Legacy_BeneficiaryId__c"
do
  obj="${obj_field%:*}"; field="${obj_field#*:}"
  exists=$(sf sobject describe --sobject "$obj" --target-org <ALIAS> --json 2>/dev/null \
    | python3 -c "import json,sys; d=json.load(sys.stdin); print('YES' if '$field' in [f['name'] for f in d['result']['fields']] else 'NO')")
  echo "$obj.$field: $exists"
done
```

Outcomes:

- **All `NO`** → skip the destructive deploy entirely. Nothing to remove.
- **Some `YES`, some `NO`** → copy `destructiveChanges.xml` to a per-org file (e.g. `destructiveChanges.<alias>.xml`), delete the `NO` lines, then deploy that file.
- **All `YES`** → deploy the committed `destructiveChanges.xml` as-is.

## Data-loss preflight (only for `YES` members that may carry data)

For each member that exists on the target, check the row count of non-null values before deleting:

```bash
sf data query --target-org <ALIAS> \
  --query "SELECT COUNT(Id) total_rows, COUNT(<Field>) populated FROM <SObject>"
```

If `populated` > 0, export those rows to CSV before the destructive run — once the column is dropped, the data is unrecoverable.

```bash
sf data query --target-org <ALIAS> --result-format csv \
  --query "SELECT Id, <Field> FROM <SObject> WHERE <Field> != null" \
  > backup-<alias>-<field>.csv
```

Quick reference for which members are likely to carry data:

| Field | Likely to have data? |
|---|---|
| `Submission__c.Submission_External_Id__c` | Yes — v1 envelope external id, populated for every prior ingest. |
| `VRNA__Policy__c.Policy_Details_JSON__c` | Yes — LOB sub-trees stashed at ingest time. |
| `VRNA__Policy__c.Submission_Id__c` | Yes — text grouper, populated for every CAP-created policy. |
| `RI_Coverage__c.Legacy_CoverageId__c` | Yes — external upsert key. |
| `RI_Location__c.Legacy_LocationId__c` | Yes — external upsert key. |
| `RI_Beneficiary__c.Legacy_BeneficiaryId__c` | Maybe — only populated for life-LOB submissions. |

## Dependency preflight (formulas, validation rules, flows, reports, list views)

```bash
sf data query --use-tooling-api --target-org <ALIAS> --query \
  "SELECT MetadataComponentType, MetadataComponentName \
   FROM MetadataComponentDependency \
   WHERE RefMetadataComponentName IN ('Submission_External_Id__c','Policy_Details_JSON__c','Submission_Id__c','Legacy_CoverageId__c','Legacy_LocationId__c','Legacy_BeneficiaryId__c')"
```

If anything turns up (a flow, a validation rule, a report column, a list view filter), fix or remove that dependency in source first — otherwise the destructive deploy fails.

## Validate (dry-run) the destructive deploy

```bash
sf project deploy validate \
    --manifest manifest/destructive-cap-cleanup/package.xml \
    --post-destructive-changes manifest/destructive-cap-cleanup/destructiveChanges.xml \
    --target-org <ALIAS> \
    --test-level RunLocalTests \
    --wait 30
```

Use `destructiveChanges.<alias>.xml` instead if you trimmed the manifest for this org.

The validate should report 0 component errors. If it errors with "No CustomField named: …", trim that member from the manifest and re-validate. If it errors with a dependency, resolve the dependency first.

## Real destructive deploy

```bash
sf project deploy start \
    --manifest manifest/destructive-cap-cleanup/package.xml \
    --post-destructive-changes manifest/destructive-cap-cleanup/destructiveChanges.xml \
    --target-org <ALIAS> \
    --test-level RunLocalTests \
    --wait 30
```

Same flags as the validate, without `validate` in the subcommand. The forward `package.xml` is intentionally empty — only the destructive payload runs.

## Smoke check after deploy

```bash
for obj_field in \
  "Submission__c:Submission_External_Id__c" \
  "VRNA__Policy__c:Policy_Details_JSON__c" \
  "VRNA__Policy__c:Submission_Id__c" \
  "RI_Coverage__c:Legacy_CoverageId__c" \
  "RI_Location__c:Legacy_LocationId__c" \
  "RI_Beneficiary__c:Legacy_BeneficiaryId__c"
do
  obj="${obj_field%:*}"; field="${obj_field#*:}"
  exists=$(sf sobject describe --sobject "$obj" --target-org <ALIAS> --json 2>/dev/null \
    | python3 -c "import json,sys; d=json.load(sys.stdin); print('YES' if '$field' in [f['name'] for f in d['result']['fields']] else 'NO')")
  echo "$obj.$field: $exists"
done
```

Every line should read `NO` after the destructive deploy completes.

## Org-by-org status tracker

Update as each org gets cleaned up.

| Org | Preflight ran | All-NO? | Deploy needed | Date deployed | Notes |
|---|---|---|---|---|---|
| `qastageb` | 2026-05-27 | Yes | No | n/a | All 6 already absent before this commit landed. |
| `cosmosqa` | 2026-05-28 | No | Yes | 2026-05-29 | Only `Submission_External_Id__c` present; trimmed manifest `destructiveChanges.cosmosqa.xml` deployed via `NoTestRun` (test gate blocked by orthogonal `NO_SINGLE_MAIL_PERMISSION` cluster). Field-drop validate ID `0AfOu00000DzYQHKA3`; real deploy ID `0AfOu00000DzdMjKAJ`. Smoke check confirmed field gone. |
| `qastagem` | — | — | — | — | |
| `qastaged` | — | — | — | — | |
| `pandora` | — | — | — | — | |
| `orion` | — | — | — | — | |
| `valorg2` | — | — | — | — | |
| `valorg3` | — | — | — | — | |
| `valorg4` | — | — | — | — | |
| Production | — | — | — | — | Likely subset present — trim the manifest before running. |

## Final cleanup criteria

Once every org in the tracker has either `Deploy needed: No` or `Date deployed` filled in:

```bash
git rm -r manifest/destructive-cap-cleanup/
```

…and commit. The destructive payload has served its purpose.
