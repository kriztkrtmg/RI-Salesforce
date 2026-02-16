#!/bin/bash
set -e

# =============================================================================
# generateTestList.sh
# =============================================================================
# Generates a comma-separated list of Apex test classes to run based on:
# - Apex classes/triggers in manifest/changed-components.xml
# - Changed Apex files that are tests (contain @isTest)
#
# Output:
#   - Prints comma-separated test class names to stdout
#   - Logs details to stderr
# =============================================================================

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2
}

MANIFEST_FILE="manifest/changed-components.xml"
CHANGED_TEST_FILES="manifest/changed-files-test.txt"
TEST_MAP_FILE="scripts/pipeline/test-map.json"

if [ ! -f "$MANIFEST_FILE" ]; then
  log "Manifest not found: $MANIFEST_FILE"
  exit 0
fi

# Extract ApexClass and ApexTrigger members from manifest
APEX_CLASSES=$(xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and text()='ApexClass']/../*[local-name()='members']/text()" "$MANIFEST_FILE" 2>/dev/null || true)
APEX_TRIGGERS=$(xmllint --xpath "//*[local-name()='types']/*[local-name()='name' and text()='ApexTrigger']/../*[local-name()='members']/text()" "$MANIFEST_FILE" 2>/dev/null || true)

# If manifest contains wildcard, fall back to empty list to avoid massive test runs
if echo "$APEX_CLASSES $APEX_TRIGGERS" | grep -q '\*'; then
  log "Manifest includes wildcard Apex members; skipping test list generation."
  exit 0
fi

declare -A TESTS

add_test_if_exists() {
  local test_name="$1"
  shopt -s nocaseglob  # Enable case-insensitive globbing
  if compgen -G "force-app/**/classes/${test_name}.cls" > /dev/null; then
    TESTS["$test_name"]=1
  fi
  shopt -u nocaseglob  # Disable it afterward (optional, for safety)
}

get_mapped_tests() {
  local key="$1"
  if [ ! -f "$TEST_MAP_FILE" ]; then
    return 0
  fi
  python3 - "$TEST_MAP_FILE" "$key" <<'PY'
import json
import sys

path = sys.argv[1]
key = sys.argv[2]
try:
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh) or {}
except Exception:
    sys.exit(0)

tests = data.get(key, [])
if isinstance(tests, str):
    tests = [tests]
if not isinstance(tests, list):
    tests = []
print(",".join([t for t in tests if isinstance(t, str) and t.strip()]))
PY
}

add_test_from_file() {
  local file_path="$1"
  if grep -qi "@isTest" "$file_path"; then
    local base_name
    base_name=$(basename "$file_path" .cls)
    TESTS["$base_name"]=1
  fi
}

# Build candidate test names from changed classes/triggers
build_candidates() {
  local name="$1"
  add_test_if_exists "${name}Test"
  add_test_if_exists "${name}_Test"
  add_test_if_exists "Test${name}"
  add_test_if_exists "${name}Tests"
  add_test_if_exists "${name}_Tests"
}

for class_name in $APEX_CLASSES; do
  mapped_tests=$(get_mapped_tests "$class_name")
  for test_name in $(echo "$mapped_tests" | tr ',' ' '); do
    [ -n "$test_name" ] && add_test_if_exists "$test_name"
  done
  build_candidates "$class_name"
done

for trigger_name in $APEX_TRIGGERS; do
  mapped_tests=$(get_mapped_tests "$trigger_name")
  for test_name in $(echo "$mapped_tests" | tr ',' ' '); do
    [ -n "$test_name" ] && add_test_if_exists "$test_name"
  done
  build_candidates "$trigger_name"
done

# Include changed Apex tests directly
if [ -f "$CHANGED_TEST_FILES" ]; then
  while IFS= read -r file_path; do
    [ -z "$file_path" ] && continue
    if [[ "$file_path" == *.cls && -f "$file_path" ]]; then
      add_test_from_file "$file_path"
    fi
  done < <(echo "$(cat "$CHANGED_TEST_FILES")" | tr ' ' '\n')
fi

if [ ${#TESTS[@]} -eq 0 ]; then
  log "No matching test classes found."
  exit 0
fi

# Output comma-separated list
printf "%s" "$(printf "%s\n" "${!TESTS[@]}" | sort -u | paste -sd ',' -)"
