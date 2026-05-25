/**
 * @description Sets the LOB Tag (Policy_Identifier_Tag__c) on VRNA__Policy__c records at insert time.
 *              Phase 1 — Anchor tagging only.  called from
 *              TF_PolicyTriggerHandler.beforeInsert.
 *
 *              Tag rules:
 *                - Anchor:    first policy on a fresh account (no other policies exist on the account)
 *                - CrossSell: bundle siblings of the Anchor (byproduct of fresh-account bundle resolution)
 *                - Winback:   left untouched - already set by RI_PolicyHelper.getPolicyClonedForWinback
 *
 *              Lineage carry-over: if VRNA__Prior_Expired_Policy__c is set AND the prior's policy type matches,
 *              the prior's tag is copied forward. LOB type changes break lineage (per VRNA-11519).
 */
public with sharing class RI_LOBTaggingService {
    private static final String TAG_ANCHOR = 'Anchor';
    private static final String TAG_CROSS_SELL = 'Cross-Sell';

    /**
     * @description PL bundle Anchor priority - lowest number wins.
     *              "Umbrella" in the spec = "Personal Umbrella" in the actual picklist.
     */
    private static final Map<String, Integer> PL_PRIORITY = new Map<String, Integer>{
        'Homeowners' => 1,
        'Personal Auto' => 2,
        'Renters' => 3,
        'Condominium' => 4,
        'Personal Umbrella' => 5
    };

    /**
     * @description CL bundle Anchor priority - lowest number wins.
     */
    private static final Map<String, Integer> CL_PRIORITY = new Map<String, Integer>{
        'BOP Liability' => 1,
        'BOP Property' => 2,
        'Business Automobile' => 3,
        'General Liability' => 4,
        'Worker\'s Compensation' => 5,
        'Commercial Cyber And Privacy Liability' => 6
    };

    /**
     * @description Public entry point. Mutates Policy_Identifier_Tag__c on the inbound records. No DML.
     * @param newPolicies Trigger.new cast to VRNA__Policy__c list.
     */
    public static void applyTagsOnInsert(List<VRNA__Policy__c> newPolicies) {
        List<VRNA__Policy__c> candidates = collectCandidates(newPolicies);
        if (candidates.isEmpty()) {
            return;
        }

        applyLineageCarryover(candidates);

        Map<Id, List<VRNA__Policy__c>> bundleByAccount = groupUntaggedByAccount(candidates);
        if (bundleByAccount.isEmpty()) {
            return;
        }

        Set<Id> accountsWithExistingPolicy = findAccountsWithExistingPolicy(
            bundleByAccount.keySet(),
            collectIds(candidates)
        );

        tagBundlesByAccountState(bundleByAccount, accountsWithExistingPolicy);
    }

    // ──────────────────────────────────────────────────────────────────────
    // Step 1 — collect candidates
    // ──────────────────────────────────────────────────────────────────────

    private static List<VRNA__Policy__c> collectCandidates(List<VRNA__Policy__c> newPolicies) {
        List<VRNA__Policy__c> candidates = new List<VRNA__Policy__c>();
        if (newPolicies == null) {
            return candidates;
        }
        for (VRNA__Policy__c p : newPolicies) {
            if (isEligibleCandidate(p)) {
                candidates.add(p);
            }
        }
        return candidates;
    }

    private static Boolean isEligibleCandidate(VRNA__Policy__c p) {
        return p.Policy_Identifier_Tag__c == null && p.VRNA__Account__c != null;
    }

    // ──────────────────────────────────────────────────────────────────────
    // Step 2 — lineage carry-over
    // ──────────────────────────────────────────────────────────────────────

    private static void applyLineageCarryover(List<VRNA__Policy__c> candidates) {
        Set<Id> priorIds = collectPriorIds(candidates);
        if (priorIds.isEmpty()) {
            return;
        }
        Map<Id, VRNA__Policy__c> priorMap = queryPriorTags(priorIds);
        for (VRNA__Policy__c p : candidates) {
            String tag = lineageTagFor(p, priorMap);
            if (tag != null) {
                p.Policy_Identifier_Tag__c = tag;
            }
        }
    }

    private static Set<Id> collectPriorIds(List<VRNA__Policy__c> candidates) {
        Set<Id> ids = new Set<Id>();
        for (VRNA__Policy__c p : candidates) {
            if (p.VRNA__Prior_Expired_Policy__c != null) {
                ids.add(p.VRNA__Prior_Expired_Policy__c);
            }
        }
        return ids;
    }

    private static Map<Id, VRNA__Policy__c> queryPriorTags(Set<Id> priorIds) {
        return new Map<Id, VRNA__Policy__c>(
            [
                SELECT Id, Policy_Identifier_Tag__c, VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE Id IN :priorIds
            ]
        );
    }

    /**
     * @description Returns the prior policy's tag iff lineage applies (same LOB and prior is tagged).
     *              Null otherwise.
     */
    private static String lineageTagFor(VRNA__Policy__c p, Map<Id, VRNA__Policy__c> priorMap) {
        if (p.VRNA__Prior_Expired_Policy__c == null) {
            return null;
        }
        VRNA__Policy__c prior = priorMap.get(p.VRNA__Prior_Expired_Policy__c);
        if (prior == null || prior.Policy_Identifier_Tag__c == null) {
            return null;
        }
        if (prior.VRNA__Policy_Type__c != p.VRNA__Policy_Type__c) {
            return null; // LOB type changed - new lineage, re-evaluate
        }
        return prior.Policy_Identifier_Tag__c;
    }

    // ──────────────────────────────────────────────────────────────────────
    // Step 3 — bucket still-untagged candidates by account
    // ──────────────────────────────────────────────────────────────────────

    private static Map<Id, List<VRNA__Policy__c>> groupUntaggedByAccount(List<VRNA__Policy__c> candidates) {
        Map<Id, List<VRNA__Policy__c>> grouped = new Map<Id, List<VRNA__Policy__c>>();
        for (VRNA__Policy__c p : candidates) {
            if (p.Policy_Identifier_Tag__c != null) {
                continue; // already tagged via lineage
            }
            List<VRNA__Policy__c> bucket = grouped.get(p.VRNA__Account__c);
            if (bucket == null) {
                bucket = new List<VRNA__Policy__c>();
                grouped.put(p.VRNA__Account__c, bucket);
            }
            bucket.add(p);
        }
        return grouped;
    }

    private static Set<Id> collectIds(List<VRNA__Policy__c> policies) {
        Set<Id> ids = new Set<Id>();
        for (VRNA__Policy__c p : policies) {
            if (p.Id != null) {
                ids.add(p.Id);
            }
        }
        return ids;
    }

    // ──────────────────────────────────────────────────────────────────────
    // Step 4 — existence check (one bulk SOQL with GROUP BY)
    // ──────────────────────────────────────────────────────────────────────

    private static Set<Id> findAccountsWithExistingPolicy(Set<Id> accountIds, Set<Id> excludeIds) {
        Set<Id> result = new Set<Id>();
        for (AggregateResult ar : queryAccountsWithExistingPolicy(accountIds, excludeIds)) {
            result.add((Id) ar.get('acctId'));
        }
        return result;
    }

    private static List<AggregateResult> queryAccountsWithExistingPolicy(Set<Id> accountIds, Set<Id> excludeIds) {
        if (excludeIds.isEmpty()) {
            return [
                SELECT VRNA__Account__c acctId
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c IN :accountIds
                GROUP BY VRNA__Account__c
            ];
        }
        return [
            SELECT VRNA__Account__c acctId
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c IN :accountIds AND Id NOT IN :excludeIds
            GROUP BY VRNA__Account__c
        ];
    }

    // ──────────────────────────────────────────────────────────────────────
    // Step 5 — tag based on account state
    //   Fresh accounts: bundle priority resolution (Anchor + bundle CrossSell)
    //   Non-fresh accounts: every candidate becomes CrossSell
    // ──────────────────────────────────────────────────────────────────────

    private static void tagBundlesByAccountState(
        Map<Id, List<VRNA__Policy__c>> bundleByAccount,
        Set<Id> accountsWithExistingPolicy
    ) {
        for (Id acctId : bundleByAccount.keySet()) {
            List<VRNA__Policy__c> bundle = bundleByAccount.get(acctId);
            if (accountsWithExistingPolicy.contains(acctId)) {
                tagAllAsCrossSell(bundle);
            } else {
                tagFreshBundle(bundle);
            }
        }
    }

    private static void tagAllAsCrossSell(List<VRNA__Policy__c> bundle) {
        for (VRNA__Policy__c p : bundle) {
            p.Policy_Identifier_Tag__c = TAG_CROSS_SELL;
        }
    }

    private static void tagFreshBundle(List<VRNA__Policy__c> bundle) {
        VRNA__Policy__c anchor = pickAnchor(bundle);
        if (anchor == null) {
            // No PL/CL bundle match - fall back to alphabetical-by-policy-type tiebreak
            // so any first policy on a fresh account still becomes the Anchor.
            anchor = pickAlphabeticalFallback(bundle);
        }
        if (anchor == null) {
            return;
        }
        anchor.Policy_Identifier_Tag__c = TAG_ANCHOR;
        for (VRNA__Policy__c sibling : bundle) {
            if (sibling.Policy_Identifier_Tag__c == null) {
                sibling.Policy_Identifier_Tag__c = TAG_CROSS_SELL;
            }
        }
    }

    private static VRNA__Policy__c pickAlphabeticalFallback(List<VRNA__Policy__c> bundle) {
        VRNA__Policy__c best = null;
        for (VRNA__Policy__c p : bundle) {
            if (best == null || compareType(p, best) < 0) {
                best = p;
            }
        }
        return best;
    }

    private static Integer compareType(VRNA__Policy__c a, VRNA__Policy__c b) {
        String aType = a.VRNA__Policy_Type__c == null ? '' : a.VRNA__Policy_Type__c;
        String bType = b.VRNA__Policy_Type__c == null ? '' : b.VRNA__Policy_Type__c;
        return aType.compareTo(bType);
    }

    /**
     * @description Picks the Anchor among a fresh-account bundle. PL priority first, then CL priority.
     *              Returns null when no LOB in the bundle matches either priority map.
     */
    @TestVisible
    private static VRNA__Policy__c pickAnchor(List<VRNA__Policy__c> bundle) {
        VRNA__Policy__c best = pickHighestRanked(bundle, PL_PRIORITY);
        if (best != null) {
            return best;
        }
        return pickHighestRanked(bundle, CL_PRIORITY);
    }

    private static VRNA__Policy__c pickHighestRanked(List<VRNA__Policy__c> bundle, Map<String, Integer> priorityMap) {
        VRNA__Policy__c best = null;
        Integer bestRank = null;
        for (VRNA__Policy__c p : bundle) {
            Integer rank = priorityMap.get(p.VRNA__Policy_Type__c);
            if (rank == null) {
                continue;
            }
            if (bestRank == null || rank < bestRank) {
                best = p;
                bestRank = rank;
            }
        }
        return best;
    }
}
