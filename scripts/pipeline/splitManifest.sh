#!/bin/bash
set -e

# =============================================================================
# splitManifest.sh
# =============================================================================
# Splits a large deployment manifest into two batches:
#   Batch 1 (batch-apex.xml)     — ApexClass + ApexTrigger types
#   Batch 2 (batch-metadata.xml) — Everything else
#
# This ensures Apex (which requires tests) is deployed separately from
# declarative metadata, reducing per-deployment size and risk.
#
# Usage:
#   ./scripts/pipeline/splitManifest.sh [manifest_path]
#
# Parameters:
#   manifest_path  - Path to the manifest (default: manifest/changed-components.xml)
#
# Output:
#   - manifest/batch-apex.xml      (ApexClass + ApexTrigger)
#   - manifest/batch-metadata.xml  (all other types)
#   - Skips creating a batch if it would be empty
# =============================================================================

MANIFEST_FILE="${1:-manifest/changed-components.xml}"
OUTPUT_DIR="manifest"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2
}

if [ ! -f "$MANIFEST_FILE" ]; then
    log "Manifest not found: $MANIFEST_FILE"
    exit 1
fi

log "Splitting manifest: $MANIFEST_FILE"

python3 - "$MANIFEST_FILE" "$OUTPUT_DIR" <<'PY'
import sys
import os
import xml.etree.ElementTree as ET

manifest_path = sys.argv[1]
output_dir = sys.argv[2]

def log(msg):
    print(f"[splitManifest] {msg}", file=sys.stderr)

APEX_TYPES = {"ApexClass", "ApexTrigger"}

tree = ET.parse(manifest_path)
root = tree.getroot()
ns = root.tag.split("}")[0] + "}" if "}" in root.tag else ""

version_el = root.find(f"{ns}version")
api_version = version_el.text if version_el is not None else "62.0"

apex_types = []
metadata_types = []

for types_el in root.findall(f"{ns}types"):
    name_el = types_el.find(f"{ns}name")
    if name_el is not None and name_el.text in APEX_TYPES:
        apex_types.append(types_el)
    else:
        metadata_types.append(types_el)

def write_manifest(types_list, filename, label):
    if not types_list:
        log(f"No {label} types found — skipping {filename}")
        return
    new_root = ET.Element("Package", xmlns="http://soap.sforce.com/2006/04/metadata")
    for t in types_list:
        new_root.append(t)
    ver = ET.SubElement(new_root, "version")
    ver.text = api_version
    new_tree = ET.ElementTree(new_root)
    ET.indent(new_tree, space="    ")
    out_path = os.path.join(output_dir, filename)
    new_tree.write(out_path, xml_declaration=True, encoding="UTF-8")
    member_count = sum(len(t.findall(f"{ns}members")) for t in types_list)
    log(f"Written {filename}: {len(types_list)} type(s), {member_count} member(s)")

write_manifest(apex_types, "batch-apex.xml", "Apex")
write_manifest(metadata_types, "batch-metadata.xml", "metadata")

log("Manifest split complete")
PY

log "Split complete. Batches:"
ls -la "$OUTPUT_DIR"/batch-*.xml 2>/dev/null || log "No batch files created"
