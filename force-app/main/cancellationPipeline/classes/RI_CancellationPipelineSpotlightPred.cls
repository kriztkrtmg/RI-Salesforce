/**
 * @description Spotlight Smart Filter predicates for the Cancellation Pipeline.
 * Each filter key returns a SOQL WHERE fragment that the QueryService AND-combines with
 * existing base/quick/advanced filters. Filter keys mirror Spotlight_Filter__mdt.Filter_Key__c.
 */
public with sharing class RI_CancellationPipelineSpotlightPred {
    // Description keywords per spotlight bucket. Each spotlight switch arm names the bucket it
    // wants; the description-match helper looks up the keywords here. Keywords are pre-normalized
    // (lowercase, single-space-separated) so they compare cleanly against normalizeForMatch output.
    private static final Map<String, List<String>> KEYWORD_BUCKETS = new Map<String, List<String>>{
        'nonPayment' => new List<String>{ 'non payment', 'nonpayment' },
        'uw' => new List<String>{ 'underwriting', 'uw' }
    };

    /**
     * @description Returns the SOQL WHERE fragment for a given Spotlight filter key.
     * @param filterKey Filter_Key__c from Spotlight_Filter__mdt
     * @return SOQL fragment, or null if the key is not recognized.
     */
    public static String buildPredicate(String filterKey) {
        if (String.isBlank(filterKey)) {
            return null;
        }

        switch on filterKey {
            when 'newNotices7Days' {
                return '(Cancellation_Notice_Received_Date__c = LAST_N_DAYS:7 ' +
                    'AND VRNA__Status__c IN (\'Pending Cancellation\', \'Cancelled\'))';
            }
            when 'nonPaymentSaveable' {
                Map<Id, VRNA__Change_Request_Endorsement__c> latestByPolicy = getLatestCancellationPchByPolicy(
                    'VRNA__Status__c = \'Pending Cancellation\'',
                    '(VRNA__Cancellation_Date__c >= LAST_N_DAYS:60 ' +
                    'AND VRNA__Cancellation_Date__c <= NEXT_N_DAYS:90)'
                );
                Set<Id> matchingIds = filterPoliciesByDescriptionBucket(latestByPolicy, 'nonPayment');
                String descClause = !matchingIds.isEmpty() ? ' OR Id IN (' + toIdLiteralList(matchingIds) + ')' : '';
                return '(VRNA__Cancellation_Date__c >= LAST_N_DAYS:60 ' +
                    'AND VRNA__Cancellation_Date__c <= NEXT_N_DAYS:90 ' +
                    'AND VRNA__Status__c = \'Pending Cancellation\' ' +
                    'AND (Latest_Cancellation_Reason__c = \'Non-Payment\'' +
                    descClause +
                    '))';
            }
            when 'nonPaymentPendingPch' {
                String pendingIds = buildNonPaymentPendingPolicyIds();
                if (pendingIds == null) {
                    return null;
                }
                return '(VRNA__Status__c = \'Pending Cancellation\' AND Id IN (' + pendingIds + '))';
            }
            when 'uwCancellationNoRemarket' {
                Map<Id, VRNA__Change_Request_Endorsement__c> latestByPolicy = getLatestCancellationPchByPolicy(
                    'VRNA__Status__c IN (\'Pending Cancellation\', \'Cancelled\')',
                    'VRNA__Cancellation_Date__c = LAST_N_DAYS:90'
                );
                Set<Id> matchingIds = filterPoliciesByDescriptionBucket(latestByPolicy, 'uw');
                String uwClause = !matchingIds.isEmpty() ? ' OR Id IN (' + toIdLiteralList(matchingIds) + ')' : '';
                return '((Latest_Cancellation_Reason__c = \'Underwriting Reasons\'' +
                    uwClause +
                    ') ' +
                    'AND (Cancellation_Tag__c = null OR Cancellation_Tag__c != \'Remarket Policy\') ' +
                    'AND VRNA__Status__c IN (\'Pending Cancellation\', \'Cancelled\') ' +
                    'AND VRNA__Cancellation_Date__c = LAST_N_DAYS:90)';
            }
            when 'cancelledNoLostReason90Days' {
                return '(VRNA__Status__c IN (\'Pending Cancellation\', \'Cancelled\') ' +
                    'AND Lost_Reason__c = null ' +
                    'AND VRNA__Cancellation_Date__c = LAST_N_DAYS:90)';
            }
            when 'lostForPrice30Days' {
                return '(VRNA__Status__c IN (\'Pending Cancellation\', \'Cancelled\') ' +
                    'AND Lost_Reason__c = \'Price\' ' +
                    'AND VRNA__Cancellation_Date__c = LAST_N_DAYS:30)';
            }
            when else {
                return null;
            }
        }
    }

    // Policy-first child subquery: fetches Pending Cancellation policies with their most recent
    // finished Cancellation PCH (LIMIT 1). VRNA__Description__c is a Long Text Area —
    // not filterable in SOQL — so the description check runs in Apex.
    @TestVisible
    private static String buildNonPaymentPendingPolicyIds() {
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                (
                    SELECT VRNA__Cancellation_Reason__c, VRNA__Description__c
                    FROM VRNA__Change_Requests_Endorsements__r
                    WHERE VRNA__Is_Pushed__c = TRUE AND VRNA__Status__c = 'Finished' AND VRNA__Type__c = 'Cancellation'
                    ORDER BY CreatedDate DESC, Id DESC
                    LIMIT 1
                )
            FROM VRNA__Policy__c
            WHERE VRNA__Status__c = 'Pending Cancellation'
        ];

        Set<Id> policyIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            if (
                policy.VRNA__Change_Requests_Endorsements__r == null ||
                policy.VRNA__Change_Requests_Endorsements__r.isEmpty()
            ) {
                continue;
            }
            VRNA__Change_Request_Endorsement__c recentPch = policy.VRNA__Change_Requests_Endorsements__r[0];
            Boolean isNonPaymentReason = 'Non-Payment'.equals(recentPch.VRNA__Cancellation_Reason__c);
            Boolean isNonPaymentDesc =
                String.isNotBlank(recentPch.VRNA__Description__c) &&
                recentPch.VRNA__Description__c.toLowerCase().replace('-', ' ').contains('non payment');
            if (isNonPaymentReason || isNonPaymentDesc) {
                policyIds.add(policy.Id);
            }
        }

        if (policyIds.isEmpty()) {
            return null;
        }
        return toIdLiteralList(policyIds);
    }

    // Normalize for substring keyword matching: lowercase, then collapse any run of
    // non-letter characters (punctuation, digits, whitespace) into a single space, then trim.
    // So "Non-Payment", "Non Payment", "NON.PAYMENT", "non_payment" all normalize to "non payment".
    @TestVisible
    private static String normalizeForMatch(String input) {
        if (String.isBlank(input)) {
            return '';
        }
        return input.toLowerCase().replaceAll('[^a-z]+', ' ').trim();
    }

    // Policy-first map of policy id → latest Cancellation PCH for the policies matching the
    // spotlight's status + cancellation-date scope. Bounded by policy count in the spotlight
    // window (≪ 50K), not by historical PCH count — replaces the unscoped PCH-first query that
    // throws Too many query rows in prod. Caller passes pre-built SOQL fragments for the outer
    // WHERE so each spotlight enforces its own scope.
    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Map<Id, VRNA__Change_Request_Endorsement__c> getLatestCancellationPchByPolicy(
        String policyStatusFilter,
        String policyCancellationDateFilter
    ) {
        String soql =
            'SELECT Id, ' +
            '(SELECT VRNA__Description__c, VRNA__Cancellation_Reason__c ' +
            'FROM VRNA__Change_Requests_Endorsements__r ' +
            'WHERE VRNA__Type__c = \'Cancellation\' ' +
            'ORDER BY CreatedDate DESC, Id DESC ' +
            'LIMIT 1) ' +
            'FROM VRNA__Policy__c ' +
            'WHERE ' +
            policyStatusFilter +
            ' AND ' +
            policyCancellationDateFilter;
        List<VRNA__Policy__c> policies = Database.query(soql);

        Map<Id, VRNA__Change_Request_Endorsement__c> latestByPolicy = new Map<Id, VRNA__Change_Request_Endorsement__c>();
        for (VRNA__Policy__c p : policies) {
            if (p.VRNA__Change_Requests_Endorsements__r != null && !p.VRNA__Change_Requests_Endorsements__r.isEmpty()) {
                latestByPolicy.put(p.Id, p.VRNA__Change_Requests_Endorsements__r[0]);
            }
        }
        return latestByPolicy;
    }

    // Returns policy ids whose latest-PCH description (from latestByPolicy) contains ANY of the
    // bucketKey's normalized keywords. Substring match on normalized text (no regex on match,
    // no SOQL on description — Long Text Area isn't filterable in SOQL).
    @TestVisible
    private static Set<Id> filterPoliciesByDescriptionBucket(
        Map<Id, VRNA__Change_Request_Endorsement__c> latestByPolicy,
        String bucketKey
    ) {
        List<String> normalizedKeywords = new List<String>();
        List<String> rawKeywords = KEYWORD_BUCKETS.get(bucketKey);
        if (rawKeywords != null) {
            for (String k : rawKeywords) {
                String n = normalizeForMatch(k);
                if (String.isNotBlank(n)) {
                    normalizedKeywords.add(n);
                }
            }
        }

        Set<Id> matchingIds = new Set<Id>();
        if (normalizedKeywords.isEmpty()) {
            return matchingIds;
        }
        for (Id policyId : latestByPolicy.keySet()) {
            String descText = latestByPolicy.get(policyId).VRNA__Description__c;
            if (String.isBlank(descText)) {
                continue;
            }
            String normalizedDesc = normalizeForMatch(descText);
            for (String k : normalizedKeywords) {
                if (normalizedDesc.contains(k)) {
                    matchingIds.add(policyId);
                    break;
                }
            }
        }
        return matchingIds;
    }

    // Serializes a set of Ids into 'a01...','a01...' form for inline injection into a dynamic
    // SOQL Id IN (...) clause. Salesforce Ids are fixed-format alphanumeric — no injection risk.
    @TestVisible
    private static String toIdLiteralList(Set<Id> ids) {
        List<String> idLiterals = new List<String>();
        for (Id pId : ids) {
            idLiterals.add('\'' + pId + '\'');
        }
        return String.join(idLiterals, ',');
    }
}
