# Salesforce CI/CD Pipeline Documentation

## Overview

This document describes the comprehensive CI/CD pipeline for Salesforce deployments using Bitbucket Pipelines. The pipeline implements intelligent conditional execution, manifest-based deployments, **Validate + Quick Deploy** for production, and independent UAT/Production deployment pipelines.

## Pipeline Architecture

### Core Components

1. **Diff Generator** - Identifies changed files across branches
2. **Code Scanner** - Performs code quality analysis
3. **Manifest Generator** - Creates deployment manifests for changed metadata
4. **Test Map Generator** - Auto-maps source classes to their test classes
5. **Test List Generator** - Builds targeted test lists from changed components (used for UAT partial deploy; production validate/deploy uses `RunLocalTests` only)
6. **Manifest Splitter** - Splits large deployments into batches
7. **Flow Cleanup** - Manages flow version limits
8. **Deployment Logic** - Handles conditional deployments and testing

### Pipeline Triggers

- **Pull Requests** → Validation only (dry-run)
- **develop** → Deploy to Dev org (auto)
- **release/qa-\*/\*** → Deploy to dedicated QA org (auto)
- **master branch** → Build only (auto); deployment via custom pipelines
- **Custom: deploy-uat** → Independent UAT deployment (manual)
- **Custom: deploy-prod** → Independent Production deployment with Validate + Quick Deploy (manual)

### Key Design Decisions

1. **UAT and Production are independent** — triggered via separate custom pipelines, not chained stages
2. **Production uses Validate + Quick Deploy** — validates with `RunLocalTests` (all local tests) **only in production**; UAT and other deploy paths use targeted `RunSpecifiedTests` when a test list is provided, then quick deploys without re-running tests
3. **Deploy only changed metadata** — master branch no longer forces full deployment
4. **Auto-generated test map** — scans the codebase to find class→test relationships
5. **Large deployment splitting** — manifests exceeding a threshold are split into Apex and metadata batches

## Detailed Workflow

### Step 1: Diff Generator (`diffGenerator.sh`)

**Purpose**: Identifies and categorizes changed files across different branch scenarios.

**Key Features**:
- Robust base detection (PR destination → main → upstream)
- Handles same-branch merges and missing remote references
- Uses `git merge-base` for stable diffing
- HEAD~1 fallback for master when diff against origin is empty (custom pipelines)
- QA branches (`release/qa-*`) force full deployment; master deploys only changed files

**File Categories**:
```bash
# Files that need code quality scanning
SCAN_FILES: .cls, .trigger, .apex, .js, .ts, .xml, .cmp, .page, .component, .lwc, .css, .html, .email, .auradoc, .design, .json

# Files that need deployment
DEPLOY_FILES: All SF files + .asset, .json, .png, .md

# Files that require tests when changed
TEST_FILES: .cls, .trigger, .apex only
```

**Output Artifacts**:
- `manifest/changed-files-scan.txt` - Files for code scanning
- `manifest/changed-files-deploy.txt` - Files for deployment
- `manifest/changed-files-test.txt` - Files requiring tests
- `manifest/no-scan-flag.txt` - Flag when no scanning needed
- `manifest/no-deployment-flag.txt` - Flag when no deployment needed
- `manifest/no-test-flag.txt` - Flag when no tests needed
- `manifest/deploy-all-flag.txt` - Flag for QA branch full deployments

### Step 2: Code Scanner (`codeScanner.sh`)

**Purpose**: Performs comprehensive code quality analysis on changed files.

**Features**:
- Uses Salesforce CLI scanner with multiple engines (PMD, ESLint, etc.)
- Color-coded output with severity levels
- Fails on ApexDoc violations
- Warns on complexity violations
- Skips scanning when `no-scan-flag.txt` exists

**Engines Used**:
- PMD (Apex)
- PMD AppExchange
- Retire.js (JavaScript)
- CPD (Copy/Paste Detection)
- ESLint LWC

### Step 3: Manifest Generator (`generateManifest.sh`)

**Purpose**: Creates deployment manifests containing only changed Salesforce metadata.

**Features**:
- Skips when `no-deployment-flag.txt` exists
- Generates `changed-components.xml` with only relevant metadata
- Filters out non-Salesforce files
- Creates artifact for deployment steps

### Step 4: Test Map Generator (`generateTestMap.sh`)

**Purpose**: Auto-generates `test-map.json` by scanning the codebase for class→test relationships.

**How It Works**:
1. Finds all `.cls` files and separates test classes (`@isTest`) from source classes
2. Finds all `.trigger` files
3. For each source class/trigger, scans every test class for word-boundary references
4. Writes the mapping to `scripts/pipeline/test-map.json`

**Usage**:
```bash
# Run locally to inspect mappings
./scripts/pipeline/generateTestMap.sh
cat scripts/pipeline/test-map.json
```

**Generated output example**:
```json
{
  "PolicyService": ["PolicyServiceTest", "PolicyRatingTest"],
  "QuoteTrigger": ["QuoteTriggerTest"]
}
```

### Step 5: Test List Generator (`generateTestList.sh`)

**Purpose**: Builds a comma-separated list of test classes for **`RunSpecifiedTests`** on **non-production** deploys (e.g. UAT custom pipeline). **Production** validate (`bitbucket-pipelines.yml`) and production deploy (`deployToOrg.sh` with org `PROD`) use **`RunLocalTests`** only and do not use this list.

**Sources** (in priority order):
1. Explicit mappings in `scripts/pipeline/test-map.json` (auto-generated)
2. Naming conventions: `{Name}Test`, `{Name}_Test`, `Test{Name}`, `{Name}Tests`, `{Name}_Tests`
3. Changed Apex files that contain `@isTest`

If no matching tests are found for a non-prod deploy, `deployToOrg.sh` falls back to `RunLocalTests`.

### Step 6: Manifest Splitter (`splitManifest.sh`)

**Purpose**: Splits large manifests into batches for safer production deployments.

**Split Strategy**:
- **Batch 1 (batch-apex.xml)**: ApexClass + ApexTrigger types — validate with tests
- **Batch 2 (batch-metadata.xml)**: All other metadata types — validate with tests (test level depends on pipeline: production uses `RunLocalTests`; others may use `RunSpecifiedTests`)

**Threshold**: Configurable via `SPLIT_THRESHOLD` repo variable (default: 5000 components)

### Step 7: Flow Cleanup (`cleanupOldFlows.sh`)

**Purpose**: Prevents deployment failures due to flow version limits.

**Features**:
- Queries all flows in the target org
- Keeps most recent 25 versions of each flow
- Only deletes inactive versions
- Supports all orgs: Dev, QA (A/B/D/M), UAT, Production

### Step 8: Deployment Logic

#### Production: Validate + Quick Deploy

Production deployments use a two-phase approach:

1. **Validate** (`sf project deploy validate`): Uploads metadata and runs tests in check-only mode. **Production** uses `RunLocalTests`; other flows may use `RunSpecifiedTests` with a generated list.
2. **Quick Deploy** (`sf project deploy quick`): Uses the validated deployment ID to apply changes instantly without re-running tests.

**Benefits**:
- Tests run during validation; if they fail, nothing is deployed
- Quick deploy is nearly instantaneous (no test re-execution)
- Safer than a single deploy-with-tests

```bash
# Phase 1: Validate with tests
# Production example — all local tests
VALIDATE_RESULT=$(sf project deploy validate --target-org PROD \
  --manifest manifest/changed-components.xml \
  -l RunLocalTests \
  -w 180 --json)

VALIDATION_ID=$(echo "$VALIDATE_RESULT" | python3 -c "...")

# Phase 2: Quick deploy (no tests)
sf project deploy quick --job-id "$VALIDATION_ID" --target-org PROD -w 60
```

#### Large Deployment Splitting

When the manifest exceeds `SPLIT_THRESHOLD` components:
1. Split into `batch-apex.xml` (ApexClass + ApexTrigger) and `batch-metadata.xml` (everything else)
2. Validate + Quick Deploy each batch sequentially
3. Each batch uses the pipeline’s test level (e.g. `RunLocalTests` for production)

## Environment-Specific Deployments

### Pull Request Validation

**Purpose**: Validates changes without deploying to production orgs.

**Process**:
1. Run diff generator, code scanner, manifest generator
2. Authenticate to VAL org
3. Determine deployment source and test level
4. Perform dry-run validation (`-c` flag)
5. Fallback to VAL2 → VAL3 → VAL4 if VAL is busy

### Develop → Dev Org

**Trigger**: Automatic on push to `develop`

**Process**: Diff → Manifest → Cleanup Flows → Deploy

### Release QA Branches → QA Orgs

**Trigger**: Automatic on push to `release/qa-*`

**Branches and Orgs**:
- `release/qa-amardeep/*` → `qastagea`
- `release/qa-bijaya/*` → `qastageb`
- `release/qa-dipika/*` → `qastaged`
- `release/qa-monika/*` → `qastagem`

**Note**: QA branches deploy ALL files (full deployment) to keep orgs in sync.

### Master → Build Only

**Trigger**: Automatic on push to `master`

**Process**: Diff → Manifest (build artifacts only, no deployment)

This validates the build on every push. Actual deployments to UAT and Production are triggered independently via custom pipelines.

### Custom Pipeline: deploy-uat

**Trigger**: Manual — Bitbucket UI → Pipelines → Run Pipeline → Custom: deploy-uat → Branch: master

**Process**:
1. Diff Generator (detects changed files against HEAD~1)
2. Generate Manifest (changed metadata only)
3. Authenticate to UAT
4. Cleanup old flow versions in UAT
5. Auto-generate test map and test list
6. Deploy with tests when required — production: `RunLocalTests`; UAT/other: `RunSpecifiedTests` when `TESTS_TO_RUN` is set, else `RunLocalTests` (or `NoTestRun` if no Apex changes, where applicable)

### Custom Pipeline: deploy-prod

**Trigger**: Manual — Bitbucket UI → Pipelines → Run Pipeline → Custom: deploy-prod → Branch: master

**Process**:
1. Diff Generator (detects changed files against HEAD~1)
2. Generate Manifest (changed metadata only)
3. Authenticate to Production
4. Auto-generate test map from codebase
5. Auto-generate test list from changed components
6. Check if manifest should be split (threshold-based)
7. **Validate** with `RunLocalTests` (production) or specified tests (UAT / other, when configured)
8. **Quick Deploy** using the validated deployment ID
9. If split: validate + quick deploy each batch sequentially

**Key**: `NoTestRun` is NEVER used for Production — Salesforce does not allow it.

## Configuration Variables

### Repository Variables

| Variable | Purpose | Default |
|----------|---------|---------|
| `DEPLOY_ALL_FILES_PR` | Deploy all files for PR validation | `false` |
| `DEPLOY_ALL_FILES_QA` | Deploy all files to QA | `false` |
| `DEPLOY_ALL_FILES_DEV` | Deploy all files to Dev | `false` |
| `UAT_TESTS` | Override: comma-separated test classes for UAT partial deploy | auto-generated from manifest |
| `SPLIT_THRESHOLD` | Component count to trigger manifest splitting | `5000` |

### Org Credentials

| Environment | Consumer Key | Username | Alias |
|-------------|--------------|----------|-------|
| Validation | `CONSUMERKEY_VAL` | `USERNAME_VAL` | PR |
| Validation 2 | `CONSUMERKEY_VAL2` | `USERNAME_VAL2` | VAL2 |
| Validation 3 | `CONSUMERKEY_VAL3` | `USERNAME_VAL3` | VAL3 |
| Validation 4 | `CONSUMERKEY_VAL4` | `USERNAME_VAL4` | VAL4 |
| Develop | `CONSUMERKEY_DEV` | `USERNAME_DEV` | DEVORG |
| QA (Stage A) | `CONSUMERKEY_QA_STAGE_A` | `USERNAME_QA_STAGE_A` | qastagea |
| QA (Stage B) | `CONSUMERKEY_QA_STAGE_B` | `USERNAME_QA_STAGE_B` | qastageb |
| QA (Stage D) | `CONSUMERKEY_QA_STAGE_D` | `USERNAME_QA_STAGE_D` | qastaged |
| QA (Stage M) | `CONSUMERKEY_QA_STAGE_M` | `USERNAME_QA_STAGE_M` | qastagem |
| UAT | `CONSUMERKEY_UAT` | `USERNAME_UAT` | UAT |
| Production | `CONSUMERKEY_PROD` | `USERNAME_PROD` | PROD |

## Error Handling

### Common Scenarios

1. **No Salesforce Files Changed**
   - Pipeline skips scanning, manifest generation, and deployment
   - Exits with success (exit 0)

2. **Validation Org Busy**
   - Detects "This test is already in the execution queue"
   - Falls back to VAL2 → VAL3 → VAL4

3. **Validation Failure (Production)**
   - `sf project deploy validate` fails → step exits with error
   - Quick deploy is NOT executed
   - No changes are applied to production

4. **Large Deployment Batch Failure**
   - If any batch validation fails, the pipeline stops
   - Previously deployed batches remain (partial deployment)
   - Re-run the full pipeline after fixing the issue

### Robust Git Diffing

- **Pull Requests**: Compares against destination branch
- **QA/Develop branches**: Compares against origin
- **Master (custom pipeline)**: Falls back to HEAD~1 when origin diff is empty
- **Missing remote refs**: Falls back to upstream or HEAD~1

## How to Trigger Deployments

### UAT Deployment
1. Go to Bitbucket → Repository → Pipelines
2. Click **Run pipeline**
3. Select **Branch: master**
4. Select **Pipeline: Custom: deploy-uat**
5. Click **Run**

### Production Deployment
1. Go to Bitbucket → Repository → Pipelines
2. Click **Run pipeline**
3. Select **Branch: master**
4. Select **Pipeline: Custom: deploy-prod**
5. Click **Run**

Both can be triggered independently — deploying to Production does NOT require a prior UAT deployment.

## Monitoring and Debugging

### Log Analysis

1. **Check flag files**: Look for `no-*-flag.txt` files in manifest directory
2. **Review diff output**: Verify correct files are identified
3. **Check test map**: Review auto-generated `test-map.json` for accuracy
4. **Examine scanner results**: Check for code quality issues
5. **Monitor validation ID**: Confirm validation succeeded before quick deploy

### Common Debug Commands

```bash
# Check what files were changed
cat manifest/changed-files-deploy.txt

# Check if flags were created
ls -la manifest/no-*-flag.txt

# Verify manifest contents
cat manifest/changed-components.xml

# Check auto-generated test map
cat scripts/pipeline/test-map.json

# Run test map generation locally
./scripts/pipeline/generateTestMap.sh
```

## Best Practices

### Development Workflow

1. **Create Feature Branch**: Start from the relevant release branch
2. **Make Changes**: Implement features with proper ApexDoc comments
3. **Test Locally**: Run tests before pushing
4. **Create Pull Request**: Target the appropriate release branch
5. **Monitor Pipeline**: Watch for validation results
6. **Merge After Approval**: Only merge after successful validation

### Test Optimization

1. **Follow naming conventions**: `{ClassName}Test` or `{ClassName}_Test` for auto-detection
2. **Keep tests focused**: One test class per source class for clear mapping
3. **Review test map**: Periodically run `generateTestMap.sh` locally to verify mappings
4. **Production vs UAT**: Production always runs all local tests on validate/deploy; UAT uses a generated specified-test list when present

### Deployment Strategy

1. **Deploy to QA first**: Validate in QA environments
2. **Deploy to UAT**: Use `Custom: deploy-uat` for independent UAT deployment
3. **Deploy to Production**: Use `Custom: deploy-prod` with Validate + Quick Deploy
4. **Monitor deployments**: Watch for errors in target orgs

## Troubleshooting

| Issue | Cause | Solution |
|-------|-------|----------|
| "No files changed" in custom pipeline | HEAD~1 fallback not finding changes | Ensure the latest merge to master contains SF files |
| Validation fails in Production | Test failures or metadata errors | Fix the issue and re-run `deploy-prod` |
| Quick deploy fails | Validation expired (10 days max) | Re-run the full `deploy-prod` pipeline |
| `NoTestRun` error in Production | Salesforce rejects NoTestRun | Production uses `RunLocalTests` when tests are required |
| Stage trigger error | `trigger: manual` on steps inside stages | Fixed: manual triggers are on stages, not steps |
| Large deployment timeout | Too many components | Set `SPLIT_THRESHOLD` lower to split into batches |
| Test map misses tests | Non-standard naming | Add entries to `test-map.json` manually or fix naming |
