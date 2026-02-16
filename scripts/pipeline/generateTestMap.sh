#!/bin/bash
set -e

# =============================================================================
# generateTestMap.sh
# =============================================================================
# Auto-generates test-map.json by scanning the codebase to discover which test
# classes reference each source class/trigger (word-boundary match).
#
# How it works:
#   1. Finds all .cls files under force-app/ and separates tests from sources
#   2. Finds all .trigger files
#   3. For each source, scans every test file for a word-boundary reference
#   4. Writes { "SourceClass": ["TestA","TestB"] } to test-map.json
#
# Usage:
#   ./scripts/pipeline/generateTestMap.sh
#
# Output:
#   - scripts/pipeline/test-map.json
# =============================================================================

FORCE_APP_DIR="force-app"
OUTPUT_FILE="scripts/pipeline/test-map.json"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2
}

if [ ! -d "$FORCE_APP_DIR" ]; then
    log "Directory not found: $FORCE_APP_DIR — writing empty map."
    echo "{}" > "$OUTPUT_FILE"
    exit 0
fi

log "Auto-generating test map from codebase..."

python3 - "$FORCE_APP_DIR" "$OUTPUT_FILE" <<'PY'
import os
import sys
import json
import re

force_app_dir = sys.argv[1]
output_file = sys.argv[2]

def log(msg):
    print(f"[generateTestMap] {msg}", file=sys.stderr)

test_classes = {}
source_classes = {}
triggers = {}

for root, _dirs, files in os.walk(force_app_dir):
    for f in files:
        full_path = os.path.join(root, f)
        if f.endswith(".cls") and not f.endswith("-meta.xml"):
            class_name = f[:-4]
            try:
                with open(full_path, "r", encoding="utf-8", errors="ignore") as fh:
                    content = fh.read()
                if re.search(r"@isTest", content, re.IGNORECASE):
                    test_classes[class_name] = full_path
                else:
                    source_classes[class_name] = full_path
            except Exception:
                pass
        elif f.endswith(".trigger") and not f.endswith("-meta.xml"):
            trigger_name = f[:-8]
            triggers[trigger_name] = full_path

log(f"Found {len(source_classes)} source classes, {len(triggers)} triggers, {len(test_classes)} test classes")

# Read all test file contents once for performance
test_contents = {}
for test_name, test_path in test_classes.items():
    try:
        with open(test_path, "r", encoding="utf-8", errors="ignore") as fh:
            test_contents[test_name] = fh.read()
    except Exception:
        pass

# Build mapping: source -> [test classes that reference it]
all_sources = {}
all_sources.update(source_classes)
all_sources.update(triggers)

test_map = {}
for source_name in sorted(all_sources.keys()):
    matching_tests = []
    pattern = re.compile(r"\b" + re.escape(source_name) + r"\b")
    for test_name, content in test_contents.items():
        if pattern.search(content):
            matching_tests.append(test_name)
    if matching_tests:
        test_map[source_name] = sorted(set(matching_tests))

mapped_count = len(test_map)
total_count = len(all_sources)
unmapped = total_count - mapped_count
log(f"Mapped {mapped_count} of {total_count} source components ({unmapped} have no test references)")

with open(output_file, "w", encoding="utf-8") as fh:
    json.dump(test_map, fh, indent=2, sort_keys=True)
    fh.write("\n")

log(f"Test map written to {output_file}")
PY

log "Test map generation complete: $OUTPUT_FILE"
