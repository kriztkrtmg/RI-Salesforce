/**
 * Anonymous Apex — Cross-Sell Recommendations Manual Verification
 * VRNA-10627 | Renegade Insurance / Veruna AMS
 *
 * Calls RI_CrossSellController.getRecommendations() for each test Account
 * created by crossSell_createTestData.apex and prints the results.
 *
 * !! BEFORE RUNNING: replace the placeholder IDs below with the real IDs
 *    printed by crossSell_createTestData.apex !!
 *
 * Run with:
 *   sf apex run --file scripts/apex/crossSell_verifyRecommendations.apex --target-org <alias>
 */

// ─── REPLACE THESE IDs WITH OUTPUT FROM crossSell_createTestData.apex ────────
Id acc1Id = '0015XXXXXXXXXXXXXXX'; // FL Homeowners only
Id acc2Id = '0015XXXXXXXXXXXXXXX'; // FL Homeowners + Auto
Id acc3Id = '0015XXXXXXXXXXXXXXX'; // FL Home Active + Auto Cancelled
Id acc4Id = '0015XXXXXXXXXXXXXXX'; // TX no policies
Id acc5Id = '0015XXXXXXXXXXXXXXX'; // FL duplicate Homeowners
// ─────────────────────────────────────────────────────────────────────────────

Map<String, Id> scenarios = new Map<String, Id>{
    'SCENARIO 1 — FL Homeowners only'            => acc1Id,
    'SCENARIO 2 — FL Home + Auto (both active)'  => acc2Id,
    'SCENARIO 3 — FL Home active / Auto cancelled' => acc3Id,
    'SCENARIO 4 — TX new prospect (no policies)' => acc4Id,
    'SCENARIO 5 — FL duplicate Homeowners'       => acc5Id
};

System.debug('');
System.debug('============================================================');
System.debug('  CROSS-SELL RECOMMENDATIONS — MANUAL VERIFICATION RESULTS');
System.debug('============================================================');

for (String label : scenarios.keySet()) {
    Id accountId = scenarios.get(label);
    System.debug('');
    System.debug('--- ' + label + ' (accountId=' + accountId + ') ---');

    try {
        List<RI_CrossSellDTO.Recommendation> recs = RI_CrossSellController.getRecommendations(accountId);

        if (recs == null) {
            System.debug('  RESULT: null returned (FAIL — should return empty list, not null)');
        } else if (recs.isEmpty()) {
            System.debug('  RESULT: Empty list (0 recommendations)');
        } else {
            System.debug('  RESULT: ' + recs.size() + ' recommendation(s)');
            for (Integer i = 0; i < recs.size(); i++) {
                RI_CrossSellDTO.Recommendation r = recs[i];
                System.debug('    [' + (i+1) + '] coverage_type=' + r.coverage_type
                    + '  priority=' + r.priority
                    + '  likelihood=' + r.likelihood_to_convert + '%'
                    + '  monthly_premium=$' + r.estimated_monthly_premium
                    + '  best_time=' + r.best_time_to_act
                );
                if (r.vehicles != null && !r.vehicles.isEmpty()) {
                    System.debug('        vehicles=' + r.vehicles.size()
                        + ' (first: ' + r.vehicles[0].year + ' ' + r.vehicles[0].make
                        + ' ' + r.vehicles[0].model + ')');
                }
                if (r.drivers != null && !r.drivers.isEmpty()) {
                    System.debug('        drivers=' + r.drivers.size()
                        + ' (first: ' + r.drivers[0].first_name + ' ' + r.drivers[0].last_name + ')');
                }
            }

            // Priority order assertion
            Boolean correctOrder = true;
            Map<String, Integer> priorityOrd = new Map<String, Integer>{
                'CRITICAL' => 0, 'HIGH' => 1, 'MEDIUM' => 2, 'LOW' => 3
            };
            for (Integer i = 0; i < recs.size() - 1; i++) {
                Integer thisOrd  = priorityOrd.containsKey(recs[i].priority)   ? priorityOrd.get(recs[i].priority)   : 99;
                Integer nextOrd  = priorityOrd.containsKey(recs[i+1].priority) ? priorityOrd.get(recs[i+1].priority) : 99;
                if (thisOrd > nextOrd) { correctOrder = false; break; }
            }
            System.debug('  Priority sort: ' + (correctOrder ? 'PASS ✓' : 'FAIL ✗ — not in CRITICAL→HIGH→MEDIUM→LOW order'));
        }

    } catch (AuraHandledException e) {
        System.debug('  AuraHandledException: ' + e.getMessage());
    } catch (Exception e) {
        System.debug('  Unexpected exception [' + e.getTypeName() + ']: ' + e.getMessage());
    }
}

System.debug('');
System.debug('============================================================');
System.debug('  Verification complete. Check DEBUG lines above.');
System.debug('============================================================');
