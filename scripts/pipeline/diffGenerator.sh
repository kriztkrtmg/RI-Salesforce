#!/bin/bash
set -e

# =============================================================================
# diffGenerator.sh
# =============================================================================
# Generates file lists for scanning, deployment, and testing based on git diff.
#
# Requires CI_BASE_SHA env var — the commit to diff against.
# Workflows must set this from github.event.before (push) or
# github.event.pull_request.base.sha (PR).
#
# Optional: CI_DEPLOY_ALL=true to force full deployment (QA branches).
#
# Output:
#   manifest/changed-files-scan.txt
#   manifest/changed-files-deploy.txt
#   manifest/changed-files-test.txt
#   manifest/no-scan-flag.txt        (if no scannable files changed)
#   manifest/no-deployment-flag.txt   (if no deployable files changed)
#   manifest/no-test-flag.txt         (if no testable files changed)
#   manifest/deploy-all-flag.txt      (if full deployment requested)
# =============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'
BOLD='\033[1m'

log() { echo -e "${BLUE}${BOLD}[$(date '+%Y-%m-%d %H:%M:%S')] - ⓘ $1${NC}"; }
ok()  { echo -e "${GREEN}${BOLD}[$(date '+%Y-%m-%d %H:%M:%S')] - ✅ $1${NC}"; }
err() { echo -e "${RED}${BOLD}[$(date '+%Y-%m-%d %H:%M:%S')] - ❌ $1${NC}"; exit 1; }

mkdir -p manifest

# ---------------------------------------------------------------------------
# 1. Resolve base SHA
# ---------------------------------------------------------------------------
BASE_SHA="${CI_BASE_SHA:-}"

if [ -z "$BASE_SHA" ] || [ "$BASE_SHA" = "0000000000000000000000000000000000000000" ]; then
    log "No base SHA provided (first push or new branch). Will deploy all files."
    echo "DEPLOY_ALL_FILES" > manifest/deploy-all-flag.txt
    # Still write empty file lists so downstream scripts don't error
    : > manifest/changed-files-scan.txt
    : > manifest/changed-files-deploy.txt
    : > manifest/changed-files-test.txt
    ok "Diff generation complete — full deployment mode."
    exit 0
fi

# Ensure the base SHA is reachable in this clone
if ! git cat-file -e "$BASE_SHA" 2>/dev/null; then
    log "Base SHA $BASE_SHA not in local clone. Fetching..."
    git fetch origin "$BASE_SHA" --depth=1 2>/dev/null || true
fi

if ! git cat-file -e "$BASE_SHA" 2>/dev/null; then
    log "Still cannot resolve base SHA after fetch. Falling back to full deployment."
    echo "DEPLOY_ALL_FILES" > manifest/deploy-all-flag.txt
    : > manifest/changed-files-scan.txt
    : > manifest/changed-files-deploy.txt
    : > manifest/changed-files-test.txt
    ok "Diff generation complete — full deployment mode (fallback)."
    exit 0
fi

log "Base SHA: $BASE_SHA"
log "Head SHA: $(git rev-parse HEAD)"

# ---------------------------------------------------------------------------
# 2. Compute changed files
# ---------------------------------------------------------------------------
CHANGED=$(git diff --name-only "$BASE_SHA" HEAD 2>/dev/null || echo "")

if [ -z "$CHANGED" ]; then
    log "No files changed between $BASE_SHA and HEAD."
    echo "NO_DEPLOYMENT_NEEDED" > manifest/no-deployment-flag.txt
    echo "NO_SCAN_NEEDED" > manifest/no-scan-flag.txt
    echo "NO_TESTS_NEEDED" > manifest/no-test-flag.txt
    : > manifest/changed-files-scan.txt
    : > manifest/changed-files-deploy.txt
    : > manifest/changed-files-test.txt
    ok "Diff generation complete — no changes detected."
    exit 0
fi

FILE_COUNT=$(echo "$CHANGED" | wc -l | tr -d ' ')
ok "Found $FILE_COUNT changed file(s)"
echo "$CHANGED" | head -30 | while read -r f; do echo "  - $f"; done
[ "$FILE_COUNT" -gt 30 ] && log "... and $((FILE_COUNT - 30)) more"

# ---------------------------------------------------------------------------
# 3. Categorise files
# ---------------------------------------------------------------------------
SCAN_FILES=$(echo "$CHANGED" | grep -E '\.(cls|trigger|apex|js|ts|xml|cmp|page|component|lwc|css|html|email|auradoc|design|json)$' || true)
DEPLOY_FILES=$(echo "$CHANGED" | grep -E '\.(cls|trigger|apex|js|ts|xml|cmp|page|component|lwc|css|html|email|auradoc|design|asset|json|png|md)$' || true)
TEST_FILES=$(echo "$CHANGED" | grep -E '\.(cls|trigger|apex)$' || true)

# ---------------------------------------------------------------------------
# 4. Add companion -meta.xml files for deployment
# ---------------------------------------------------------------------------
ENHANCED_DEPLOY="$DEPLOY_FILES"
while IFS= read -r file; do
    [ -z "$file" ] && continue
    # If source file changed, include its -meta.xml
    if [ -f "${file}-meta.xml" ]; then
        ENHANCED_DEPLOY="${ENHANCED_DEPLOY}"$'\n'"${file}-meta.xml"
    fi
    # If -meta.xml changed, include the source file
    if [[ "$file" == *-meta.xml ]] && [ -f "${file%-meta.xml}" ]; then
        ENHANCED_DEPLOY="${ENHANCED_DEPLOY}"$'\n'"${file%-meta.xml}"
    fi
done <<< "$DEPLOY_FILES"
DEPLOY_FILES=$(echo "$ENHANCED_DEPLOY" | sort -u | grep -v '^$' || true)

# ---------------------------------------------------------------------------
# 5. Write output (space-separated for generateManifest.sh compatibility)
# ---------------------------------------------------------------------------
echo "$SCAN_FILES" | tr '\n' ' ' > manifest/changed-files-scan.txt
echo "$DEPLOY_FILES" | tr '\n' ' ' > manifest/changed-files-deploy.txt
echo "$TEST_FILES" | tr '\n' ' ' > manifest/changed-files-test.txt

chmod 644 manifest/changed-files-scan.txt manifest/changed-files-deploy.txt manifest/changed-files-test.txt

# Flag files
[ -z "$SCAN_FILES" ] && echo "NO_SCAN_NEEDED" > manifest/no-scan-flag.txt && log "No scannable files. Created no-scan-flag.txt"
[ -z "$DEPLOY_FILES" ] && echo "NO_DEPLOYMENT_NEEDED" > manifest/no-deployment-flag.txt && log "No deployable files. Created no-deployment-flag.txt"
[ -z "$TEST_FILES" ] && echo "NO_TESTS_NEEDED" > manifest/no-test-flag.txt && log "No testable files. Created no-test-flag.txt"

# Force full deployment if requested (QA branches)
if [ "${CI_DEPLOY_ALL:-false}" = "true" ]; then
    echo "DEPLOY_ALL_FILES" > manifest/deploy-all-flag.txt
    rm -f manifest/no-deployment-flag.txt
    log "CI_DEPLOY_ALL=true — created deploy-all-flag.txt"
fi

SCAN_COUNT=$(echo "$SCAN_FILES" | grep -c . || echo 0)
DEPLOY_COUNT=$(echo "$DEPLOY_FILES" | grep -c . || echo 0)
TEST_COUNT=$(echo "$TEST_FILES" | grep -c . || echo 0)
ok "Diff generation complete — scan=$SCAN_COUNT deploy=$DEPLOY_COUNT test=$TEST_COUNT"
