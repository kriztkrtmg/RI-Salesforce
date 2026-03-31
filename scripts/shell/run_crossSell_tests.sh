#!/usr/bin/env bash
# =============================================================================
# run_crossSell_tests.sh
# VRNA-10627 — Cross-Sell Recommendations full test execution
# Usage: ./scripts/shell/run_crossSell_tests.sh <org-alias>
# =============================================================================
set -euo pipefail

ORG="${1:-}"
if [[ -z "$ORG" ]]; then
  echo "Usage: $0 <org-alias>"
  echo "  Example: $0 renegade-scratch"
  exit 1
fi

echo ""
echo "============================================================"
echo "  VRNA-10627 Cross-Sell — Test Execution"
echo "  Target org : $ORG"
echo "============================================================"
echo ""

# ── 1. Deploy cross-sell module ───────────────────────────────────────────────
echo "[1/4] Deploying crossSellRecommendations module..."
sf project deploy start \
  --source-dir force-app/main/crossSellRecommendations \
  --target-org "$ORG" \
  --wait 10
echo "      Deploy complete."
echo ""

# ── 2. Create test data ───────────────────────────────────────────────────────
echo "[2/4] Creating test data (5 Account scenarios)..."
sf apex run \
  --file scripts/apex/crossSell_createTestData.apex \
  --target-org "$ORG" \
  --log-level DEBUG
echo "      Test data created. Copy Account IDs from debug log above."
echo "      Then update scripts/apex/crossSell_verifyRecommendations.apex with the IDs."
echo ""

# ── 3. Run Apex test classes ──────────────────────────────────────────────────
echo "[3/4] Running Apex test classes..."
sf apex run test \
  --class-names RI_CrossSellController_TEST,RI_CrossSellService_TEST,RI_CrossSellApiClient_TEST \
  --target-org "$ORG" \
  --wait 10 \
  --result-format human \
  --output-dir test-results/crossSell
echo ""

# ── 4. Print coverage summary ─────────────────────────────────────────────────
echo "[4/4] Apex code coverage summary..."
sf apex run test \
  --class-names RI_CrossSellController_TEST,RI_CrossSellService_TEST,RI_CrossSellApiClient_TEST \
  --target-org "$ORG" \
  --wait 10 \
  --result-format json \
  --output-dir test-results/crossSell \
  --code-coverage 2>/dev/null | \
  python3 -c "
import sys, json
data = json.load(sys.stdin)
coverage = data.get('result', {}).get('coverage', {}).get('coverage', [])
if not coverage:
    print('  (No coverage data available in JSON output)')
    sys.exit(0)
targets = ['RI_CrossSellController', 'RI_CrossSellService', 'RI_CrossSellApiClient', 'RI_CrossSellDTO']
print()
print('  {:<40s} {:>8s}'.format('Class', 'Coverage'))
print('  ' + '-'*50)
for c in coverage:
    name = c.get('name', '')
    if any(t in name for t in targets):
        pct = c.get('percentage', 0)
        flag = '✓' if pct >= 75 else '✗'
        print('  {:<40s} {:>7.1f}%  {}'.format(name, pct, flag))
print()
" 2>/dev/null || echo "  (install python3 to see parsed coverage table)"

echo ""
echo "============================================================"
echo "  Done. Results saved to test-results/crossSell/"
echo "============================================================"
echo ""
echo "NEXT STEP: once you have the Account IDs from step 2,"
echo "  edit scripts/apex/crossSell_verifyRecommendations.apex"
echo "  then run:"
echo "  sf apex run --file scripts/apex/crossSell_verifyRecommendations.apex --target-org $ORG"
