# Salesforce CI/CD Pipeline Documentation

## Overview

This document describes the comprehensive CI/CD pipeline for Salesforce deployments using Bitbucket Pipelines. The pipeline implements intelligent conditional execution, manifest-based deployments, and robust error handling to ensure efficient and reliable deployments.

## Pipeline Architecture

### Core Components

1. **Diff Generator** - Identifies changed files across branches
2. **Code Scanner** - Performs code quality analysis
3. **Manifest Generator** - Creates deployment manifests
4. **Flow Cleanup** - Manages flow version limits
5. **Deployment Logic** - Handles conditional deployments and testing

### Pipeline Triggers

- **Pull Requests** → Validation only (dry-run)
- **release/qa-*/*** → Deploy to dedicated QA org (auto)
- **master branch** → UAT deploy (manual) and Production deploy (manual)

## Detailed Workflow

### Step 1: Diff Generator (`diffGenerator.sh`)

**Purpose**: Identifies and categorizes changed files across different branch scenarios.

**Key Features**:
- Robust base detection (PR destination → main → upstream)
- Handles same-branch merges and missing remote references
- Uses `git merge-base` for stable diffing
- Fallback to `HEAD~1` if no base can be determined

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

### Step 2: Code Scanner (`codeScanner.sh`)

**Purpose**: Performs comprehensive code quality analysis on changed files.

**Features**:
- Uses Salesforce CLI scanner with multiple engines (PMD, ESLint, etc.)
- Color-coded output with severity levels
- Fails on ApexDoc violations
- Warns on complexity violations
- Skips scanning when `no-scan-flag.txt` exists

**Note**: PMD is run via Code Scanner; the standalone PMD pipeline step has been removed.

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

### Step 4: Flow Cleanup (`cleanupOldFlows.sh`)

**Purpose**: Prevents deployment failures due to flow version limits.

**Features**:
- Reads flow names from `manifest/changed-components.xml`
- Keeps most recent 25 versions of each flow
- Only deletes inactive versions
- Preserves active flow versions
- Skips when no deployment needed

### Step 5: Deployment Logic

**Conditional Execution Flow**:

#### 5.1 Check if Deployment is Needed
```bash
if [ -f "manifest/no-deployment-flag.txt" ]; then
    echo "✅ No Salesforce files changed. Skipping deployment."
    exit 0
fi
```

#### 5.2 Determine What to Deploy
```bash
if [ -f "manifest/changed-components.xml" ] && [ "$DEPLOY_ALL_FILES_*" != "true" ]; then
    DEPLOY_SOURCE="manifest/changed-components.xml"
    echo "📦 Deploying specific components from manifest file"
else
    DEPLOY_SOURCE="force-app/main"
    echo "📦 Deploying all files"
fi
```

#### 5.3 Determine if Tests are Needed
```bash
if [ -f "manifest/no-test-flag.txt" ] || [ ! -f "manifest/changed-components.xml" ]; then
    echo "✅ No tests needed. Deploying without tests."
    sf project deploy start -d "$DEPLOY_SOURCE"
else
    echo "🧪 Tests needed. Running tests before deployment."
    sf project deploy start -l RunLocalTests -d "$DEPLOY_SOURCE"
fi
```

## Environment-Specific Deployments

### Pull Request Validation

**Purpose**: Validates changes without deploying to production orgs.

**Process**:
1. Authenticate to VAL org
2. Clean up old flow versions
3. Check deployment flags
4. Determine deployment source
5. Run tests if needed
6. Perform dry-run validation
7. Fallback to VAL2/VAL3/VAL4 if VAL is busy

**Validation Org Fallback**:
- Primary: VAL org
- Fallback: VAL2 → VAL3 → VAL4
- Each org uses same logic and flags
- Exits on first successful validation

### Release QA Branches → QA Orgs

**Purpose**: Deploy to dedicated QA environments with conditional testing.

**Branches and Orgs**:
- `release/qa-amardeep/*` → `qastagea`
- `release/qa-bijaya/*` → `qastageb`
- `release/qa-dipika/*` → `qastaged`
- `release/qa-monika/*` → `qastagem`

**Process**:
1. Run all pipeline steps
2. Authenticate to the branch-mapped QA org
3. Clean up old flow versions
4. Check test flags
5. Deploy with or without tests based on changes
6. Auto trigger on push

### Master Branch → UAT (Manual)

**Purpose**: Deploy to UAT environment with conditional testing.

**Process**:
1. Run all pipeline steps
2. Generate a single master build manifest
3. Authenticate to UAT org
4. Clean up old flow versions
5. Run tests (specified via `UAT_TESTS` or auto-generated)
6. Deploy using the master build manifest
7. Manual trigger required

### Master Branch → Production (Manual)

**Purpose**: Deploy to production environment.

**Process**:
1. Reuse the same master build manifest generated earlier
2. Deploy to Production from that manifest
3. Manual trigger required
4. No flow cleanup (production stability)
5. Test level:
   - `NoTestRun` if no Apex changes
   - `NoTestRun` if UAT already validated tests for this build
   - `RunSpecifiedTests` if `PROD_TESTS` is set or generated
   - `RunLocalTests` otherwise

## Configuration Variables

### Repository Variables

| Variable | Purpose | Default |
|----------|---------|---------|
| `DEPLOY_ALL_FILES_PR` | Deploy all files for PR validation | `false` |
| `DEPLOY_ALL_FILES_QA` | Deploy all files to QA | `false` |
| `DEPLOY_ALL_FILES_UAT` | Deploy all files to UAT | `false` |
| `DEPLOY_ALL_FILES_PROD` | Deploy all files to Production | `true` |
| `RUN_CODE_SCANNER` | Enable/disable code scanning | `true` |
| `PROD_TESTS` | Comma-separated test class list for prod (auto-generated if empty) | empty |
| `UAT_TESTS` | Comma-separated test class list for UAT (auto-generated if empty) | empty |

### Test List Generation

The script `scripts/pipeline/generateTestList.sh` builds a comma-separated list of
test classes based on:

- Apex classes/triggers in `manifest/changed-components.xml`
- Changed Apex classes that contain `@isTest`
- Optional explicit mappings in `scripts/pipeline/test-map.json`

If no matching tests are found, production falls back to `RunLocalTests`
when Apex changes exist.

### Test Mapping File

Use `scripts/pipeline/test-map.json` to define explicit mappings from
classes/triggers to test classes. Example:

```json
{
  "PolicyService": ["PolicyServiceTest", "PolicyRatingTest"],
  "QuoteTrigger": ["QuoteTriggerTest"]
}
```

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
   - Clear logging indicates why steps were skipped

2. **Validation Org Busy**
   - Detects "This test is already in the execution queue" message
   - Automatically falls back to next available validation org
   - Tries VAL2 → VAL3 → VAL4 in sequence

3. **Test Failures**
   - Fails pipeline with clear error messages
   - Shows test output for debugging
   - Prevents deployment of failing code

4. **Deployment Failures**
   - Fails pipeline with deployment error details
   - Shows specific error messages from Salesforce
   - Prevents promotion of broken deployments

### Robust Git Diffing

The pipeline handles various git scenarios:

- **Pull Requests**: Compares against destination branch
- **Same-branch merges**: Uses merge-base for stable comparison
- **Missing remote refs**: Falls back to upstream or HEAD~1
- **First commits**: Gracefully handles HEAD~1 not existing

## Benefits

### Efficiency
- **Targeted Deployments**: Only deploys changed components
- **Conditional Execution**: Skips unnecessary steps
- **Resource Optimization**: Reduces deployment time and org load

### Reliability
- **Robust Error Handling**: Handles edge cases gracefully
- **Validation Fallback**: Multiple validation orgs prevent bottlenecks
- **Flow Management**: Prevents version limit failures

### Maintainability
- **Clear Logging**: Detailed output for debugging
- **Modular Design**: Each step is independent and testable
- **Configuration Driven**: Easy to modify behavior via variables

## Monitoring and Debugging

### Log Analysis

1. **Check flag files**: Look for `no-*-flag.txt` files in manifest directory
2. **Review diff output**: Verify correct files are identified
3. **Examine scanner results**: Check for code quality issues
4. **Monitor deployment logs**: Look for specific error messages

### Common Debug Commands

```bash
# Check what files were changed
cat manifest/changed-files-deploy.txt

# Check if flags were created
ls -la manifest/no-*-flag.txt

# Verify manifest contents
cat manifest/changed-components.xml

# Check scanner results
cat scanner-results.json | jq '.'
```

## Best Practices

### Development Workflow

1. **Create Feature Branch**: Start from the relevant release branch
2. **Make Changes**: Implement features with proper ApexDoc comments
3. **Test Locally**: Run tests before pushing
4. **Create Pull Request**: Target the appropriate release branch
5. **Monitor Pipeline**: Watch for validation results
6. **Merge After Approval**: Only merge after successful validation

### Deployment Strategy

1. **Use Feature Flags**: Implement feature toggles for gradual rollouts
2. **Monitor Deployments**: Watch for errors in target orgs
3. **Test in Lower Environments**: Validate in QA before UAT
4. **Production Deployment**: Only deploy stable, tested code

### Maintenance

1. **Regular Cleanup**: Monitor flow versions in all orgs
2. **Update Dependencies**: Keep Salesforce CLI and tools updated
3. **Review Logs**: Regularly check pipeline logs for issues
4. **Optimize Performance**: Adjust timeouts and limits as needed

## Troubleshooting

### Pipeline Failures

| Issue | Cause | Solution |
|-------|-------|----------|
| "No files changed" but pipeline runs | Git diff logic | Check base branch detection |
| Scanner fails | Missing dependencies | Install required tools |
| Deployment fails | Flow version limits | Run flow cleanup |
| Validation org busy | Concurrent pipelines | Wait or use fallback orgs |
| Tests fail | Code issues | Fix failing tests locally |

### Common Fixes

1. **Reset Pipeline**: Re-run failed pipeline steps
2. **Check Variables**: Verify all required variables are set
3. **Update Credentials**: Ensure org credentials are valid
4. **Clear Artifacts**: Remove old manifest files if needed

## Conclusion

This CI/CD pipeline provides a robust, efficient, and maintainable solution for Salesforce deployments. It balances automation with safety, ensuring that only tested, quality code reaches production while minimizing unnecessary processing and resource usage.

The pipeline's intelligent conditional execution and comprehensive error handling make it suitable for teams of any size, from small development groups to large enterprise organizations with complex deployment requirements.
