/**
 * @description Spotlight Smart Filter predicates for the Cancellation Pipeline.
 * Each filter key returns a SOQL WHERE fragment that the QueryService AND-combines with
 * existing base/quick/advanced filters. Filter keys mirror Spotlight_Filter__mdt.Filter_Key__c.
 */
public with sharing class RI_CancellationPipelineSpotlightPred {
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
                String descIds = buildDescriptionPolicyIds(new List<String>{ 'non payment', 'nonpayment' });
                String descClause = descIds != null ? ' OR Id IN (' + descIds + ')' : '';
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
                String uwIds = buildDescriptionPolicyIds(new List<String>{ 'underwriting', 'uw' });
                String uwClause = uwIds != null ? ' OR Id IN (' + uwIds + ')' : '';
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

        List<String> idLiterals = new List<String>();
        for (Id pId : policyIds) {
            idLiterals.add('\'' + pId + '\'');
        }
        return String.join(idLiterals, ',');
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

    // VRNA__Description__c is a Long Text Area — not filterable in SOQL, so filter in Apex.
    // A PCH matches if its normalized description contains ANY of the normalized keywords as a substring.
    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static String buildDescriptionPolicyIds(List<String> keywords) {
        List<VRNA__Change_Request_Endorsement__c> pches = [
            SELECT VRNA__Policy__c, VRNA__Description__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE VRNA__Type__c = 'Cancellation' AND VRNA__Policy__c != NULL
        ];

        List<String> normalizedKeywords = new List<String>();
        if (keywords != null) {
            for (String k : keywords) {
                String n = normalizeForMatch(k);
                if (String.isNotBlank(n)) {
                    normalizedKeywords.add(n);
                }
            }
        }

        Set<Id> policyIds = new Set<Id>();
        for (VRNA__Change_Request_Endorsement__c pch : pches) {
            if (String.isBlank(pch.VRNA__Description__c)) {
                continue;
            }
            String normalizedDesc = normalizeForMatch(pch.VRNA__Description__c);
            for (String k : normalizedKeywords) {
                if (normalizedDesc.contains(k)) {
                    policyIds.add(pch.VRNA__Policy__c);
                    break;
                }
            }
        }

        if (policyIds.isEmpty()) {
            return null;
        }

        List<String> idLiterals = new List<String>();
        for (Id pId : policyIds) {
            idLiterals.add('\'' + pId + '\'');
        }
        return String.join(idLiterals, ',');
    }
}
