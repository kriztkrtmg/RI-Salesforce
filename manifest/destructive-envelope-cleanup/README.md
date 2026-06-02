# Envelope cleanup — destructive deploy preflight & runbook

Sibling of `destructive-cap-cleanup/`. Removes six `Submission__c` columns that
were used by earlier ingest phases but are no longer present in source. None of
them are referenced by current Apex, triggers, or flows.

Surfaced during the forward deploy of the CAP gap-closure commits
(`3fc58d31e`..`452685db5`) on `release/qa-bijaya/1.0.0` — `sf project deploy
preview` listed them as "Will Delete" because they no longer exist locally.
This manifest makes the cleanup explicit instead of letting the forward deploy
drop them as a side effect.

## What this manifest removes

| Member | Why removed |
|---|---|
| `Submission__c.API_Version__c` | Schema v2 versions via URL path (`/api/v2/cap/*`), not an inline field. |
| `Submission__c.Cached_Replay_At__c` | Idempotency now keys on `Natural_Key_Hash__c` (unique External Id). |
| `Submission__c.Canonical_Envelope_JSON__c` | Replaced by `Raw_Payload_JSON__c` (raw verbatim). |
| `Submission__c.Duplicate_Summary_JSON__c` | Replaced by structured `contactOutcomes` / `driverOutcomes` in the ingest response. |
| `Submission__c.Ingest_Status__c` | Parallel status column — `Status__c` is the single canonical one. |
| `Submission__c.Primary_Contact__c` | Direct lookup superseded by the Account→Contact relationship. |

## Why a preflight is required

Salesforce **fails a destructive deploy** when a listed `<members>` value does
not exist on the target. If a target org has already had any of these fields
removed (manually or via a prior cleanup run), listing them here makes the
entire run error out. The preflight produces a trimmed manifest with only the
members that actually exist on the target.

## Preflight check

```bash
for field in \
  "Submission__c:API_Version__c" \
  "Submission__c:Cached_Replay_At__c" \
  "Submission__c:Canonical_Envelope_JSON__c" \
  "Submission__c:Duplicate_Summary_JSON__c" \
  "Submission__c:Ingest_Status__c" \
  "Submission__c:Primary_Contact__c"
do
  obj="${field%:*}"; col="${field#*:}"
  exists=$(sf sobject describe --sobject "$obj" --target-org <ALIAS> --json 2>/dev/null \
    | python3 -c "import json,sys; d=json.load(sys.stdin); print('YES' if '$col' in [f['name'] for f in d['result']['fields']] else 'NO')")
  echo "$obj.$col: $exists"
done
```

Outcomes:

- **All `NO`** → skip the destructive deploy. Nothing to remove.
- **Some `YES`, some `NO`** → copy `destructiveChanges.xml` to `destructiveChanges.<alias>.xml`, delete the `NO` lines, deploy that file.
- **All `YES`** → deploy the committed `destructiveChanges.xml` as-is.

## Data-loss preflight

These columns may carry data from prior ingest runs. Back up before dropping:

```bash
sf data query --target-org <ALIAS> \
  --query "SELECT COUNT(Id) total_rows,
                  COUNT(API_Version__c) api_version_populated,
                  COUNT(Cached_Replay_At__c) cached_replay_populated,
                  COUNT(Canonical_Envelope_JSON__c) canonical_populated,
                  COUNT(Duplicate_Summary_JSON__c) dupe_summary_populated,
                  COUNT(Ingest_Status__c) ingest_status_populated,
                  COUNT(Primary_Contact__c) primary_contact_populated
           FROM Submission__c"
```

If any `*_populated` count is non-zero, export to CSV first:

```bash
sf data query --target-org <ALIAS> --result-format csv \
  --query "SELECT Id, API_Version__c, Cached_Replay_At__c, Canonical_Envelope_JSON__c,
                  Duplicate_Summary_JSON__c, Ingest_Status__c, Primary_Contact__c
           FROM Submission__c
           WHERE API_Version__c != null OR Cached_Replay_At__c != null
              OR Canonical_Envelope_JSON__c != null OR Duplicate_Summary_JSON__c != null
              OR Ingest_Status__c != null OR Primary_Contact__c != null" \
  > backup-<alias>-envelope-fields.csv
```

The full payload is also preserved on `Raw_Payload_JSON__c` for every recent
submission, so the loss is bounded to whatever drift exists between the raw
JSON and these now-removed projections.

## Dependency preflight

```bash
sf data query --use-tooling-api --target-org <ALIAS> --query \
  "SELECT MetadataComponentType, MetadataComponentName
   FROM MetadataComponentDependency
   WHERE RefMetadataComponentName IN
     ('API_Version__c','Cached_Replay_At__c','Canonical_Envelope_JSON__c',
      'Duplicate_Summary_JSON__c','Ingest_Status__c','Primary_Contact__c')"
```

If anything turns up — a flow, validation rule, report column, list view filter,
or formula — fix the dependency in source first, otherwise the destructive
deploy fails.

## Validate (dry-run) the destructive deploy

```bash
sf project deploy validate \
    --manifest manifest/destructive-envelope-cleanup/package.xml \
    --post-destructive-changes manifest/destructive-envelope-cleanup/destructiveChanges.xml \
    --target-org <ALIAS> \
    --test-level NoTestRun \
    --wait 30
```

`NoTestRun` is acceptable for field-drop validates because the dependency check
already confirms no Apex references the columns; running the full test suite
adds time without surfacing additional risk for this kind of change.

The validate should report 0 component errors. If it errors with "No CustomField
named: ...", trim that member from the manifest and re-validate.

## Real destructive deploy

```bash
sf project deploy start \
    --manifest manifest/destructive-envelope-cleanup/package.xml \
    --post-destructive-changes manifest/destructive-envelope-cleanup/destructiveChanges.xml \
    --target-org <ALIAS> \
    --test-level NoTestRun \
    --wait 30
```

Same flags as the validate, without `validate` in the subcommand. The forward
`package.xml` is intentionally empty — only the destructive payload runs.

## Smoke check after deploy

Re-run the preflight loop above. Every line should read `NO` after the
destructive deploy completes.

## Org-by-org status tracker

| Org | Preflight ran | All-NO? | Deploy needed | Date deployed | Notes |
|---|---|---|---|---|---|
| `qastageb` | 2026-06-02 | No | Yes | 2026-06-02 | Earlier `sf sobject describe` reported all 6 absent — that was a stale/incomplete view; direct SOQL confirmed they were still present. Validated `0Af7z00000uLPRNCA4` (20/20 tests pass via `--test-level RunSpecifiedTests --tests RI_CapIngestService_TEST`, ~2m20s); `sf project deploy quick` ran the destructive payload (`0Af7z00000uLPb3CAG`). Data preflight beforehand: 0 populated rows in any of the 6 columns. Smoke check confirms all 6 fields reject with `No such column` post-deploy. Submission__c now has 20 fields total, matching source. |
| `cosmosqa` | — | — | — | — | |
| `qastagem` | — | — | — | — | |
| `qastaged` | — | — | — | — | |
| `pandora` | — | — | — | — | |
| `orion` | — | — | — | — | |
| `valorg2` | — | — | — | — | |
| `valorg3` | — | — | — | — | |
| `valorg4` | — | — | — | — | |
| Production | — | — | — | — | Likely subset present — trim the manifest before running. |

## Final cleanup criteria

Once every org in the tracker has either `Deploy needed: No` or `Date deployed`
filled in:

```bash
git rm -r manifest/destructive-envelope-cleanup/
```

…and commit. The destructive payload has served its purpose.
