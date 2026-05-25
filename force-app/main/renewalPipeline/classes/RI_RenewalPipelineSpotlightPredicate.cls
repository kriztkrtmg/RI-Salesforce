/**
 * @description Spotlight Smart Filter predicates for the Renewal Pipeline.
 * Each filter key returns a SOQL WHERE fragment that the QueryService AND-combines with
 * existing base/quick/advanced filters. Filter keys mirror Spotlight_Filter__mdt.Filter_Key__c.
 */
public with sharing class RI_RenewalPipelineSpotlightPredicate {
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
            when 'expiredStillPending' {
                return '(VRNA__Expiration_Date__c = LAST_N_DAYS:60 ' +
                    'AND (VRNA__Superseded_By__c = null ' +
                    'OR VRNA__Superseded_By__r.RecordType.Name NOT IN (\'Written PL\', \'Written CL\', \'Written Benefits\') ' +
                    'OR VRNA__Superseded_By__r.VRNA__Status__c != \'Not Written (Not Sold)\') ' +
                    'AND VRNA__Superseded_By__r.CCV_Policy__c = false' +
                    ')';
            }
            when 'nonRenewalsNotExpired' {
                return '(VRNA__Expiration_Date__c = NEXT_N_DAYS:90 ' +
                    'AND Carrier_Non_Renewal__c = true ' +
                    'AND VRNA__Status__c = \'Non-Renewed\' ' +
                    'AND (VRNA__Superseded_By__c = null ' +
                    'OR VRNA__Superseded_By__r.RecordType.Name NOT IN (\'Written PL\', \'Written CL\', \'Written Benefits\') ' +
                    'OR VRNA__Superseded_By__r.VRNA__Status__c != \'Not Written (Not Sold)\') ' +
                    'AND VRNA__Superseded_By__r.CCV_Policy__c = false' +
                    ')';
            }
            when 'nonRenewalsNoQuote' {
                return '(VRNA__Expiration_Date__c = LAST_N_DAYS:30 ' +
                    'AND Carrier_Non_Renewal__c = true ' +
                    'AND VRNA__Superseded_By__r.Alternative_Quotes_Obtained__c = false ' +
                    'AND (VRNA__Superseded_By__c = null ' +
                    'OR VRNA__Superseded_By__r.RecordType.Name NOT IN (\'Written PL\', \'Written CL\', \'Written Benefits\') ' +
                    'OR VRNA__Superseded_By__r.VRNA__Status__c != \'Not Written (Not Sold)\') ' +
                    'AND VRNA__Superseded_By__r.CCV_Policy__c = false' +
                    ')';
            }
            when 'priceIncreaseNoEndorsement' {
                return '(VRNA__Superseded_By__r.Renewal_Price_Increase_Pct__c > 15 ' +
                    'AND VRNA__Expiration_Date__c = NEXT_N_DAYS:60 ' +
                    'AND Service_Related_Risks__c INCLUDES (\'No_Endorsement_Or_Claim_This_Term\') ' +
                    'AND VRNA__Superseded_By__r.VRNA__Status__c != \'Not Written (Not Sold)\' ' +
                    'AND VRNA__Superseded_By__r.CCV_Policy__c = false' +
                    ')';
            }
            when 'priceIncreaseAboveThreshold' {
                return '(VRNA__Superseded_By__r.Renewal_Price_Increase_Pct__c > 15 ' +
                    'AND VRNA__Expiration_Date__c = NEXT_N_DAYS:60 ' +
                    'AND VRNA__Superseded_By__r.VRNA__Status__c != \'Not Written (Not Sold)\' ' +
                    'AND VRNA__Superseded_By__r.CCV_Policy__c = false' +
                    ')';
            }
            when 'esMortgageManualPay' {
                return '(' +
                    '(Billed_Via_Broker__c = true ' +
                    'OR Payment_Type__c = \'Mortgagee Pay\' ' +
                    'OR Pay_Mode__c = \'Manual\') ' +
                    'AND VRNA__Expiration_Date__c = NEXT_N_DAYS:30 ' +
                    'AND VRNA__Superseded_By__r.VRNA__Status__c != \'Not Written (Not Sold)\' ' +
                    'AND VRNA__Superseded_By__r.CCV_Policy__c = false' +
                    ')';
            }
            when 'uwCancellationNoRemarket' {
                String ids = buildUwCancellationPolicyIds();
                if (ids == null) {
                    return null;
                }
                return '(Id IN (' +
                    ids +
                    ') ' +
                    'AND (VRNA__Superseded_By__c = null ' +
                    'OR VRNA__Superseded_By__r.VRNA__Status__c NOT IN ' +
                    '(\'New\', \'Renewal\', \'Rewritten\', \'Not Written (Not Sold)\', \'Pending Cancellation\')))';
            }
            when else {
                return null;
            }
        }
    }

    // Fetches policies with a cancellation notice in the last 90 days, then checks their
    // most recent Cancellation PCH for UW reason or UW-related description in Apex
    // (VRNA__Description__c is a Long Text Area — not filterable in SOQL).
    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static String buildUwCancellationPolicyIds() {
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                (
                    SELECT VRNA__Cancellation_Reason__c, VRNA__Description__c
                    FROM VRNA__Change_Requests_Endorsements__r
                    WHERE VRNA__Type__c = 'Cancellation'
                    ORDER BY CreatedDate DESC, Id DESC
                    LIMIT 1
                )
            FROM VRNA__Policy__c
            WHERE Cancellation_Notice_Received_Date__c = LAST_N_DAYS:90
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
            Boolean isUwReason = 'Underwriting Reasons'.equals(recentPch.VRNA__Cancellation_Reason__c);
            Boolean isUwDesc =
                String.isNotBlank(recentPch.VRNA__Description__c) &&
                (recentPch.VRNA__Description__c.toLowerCase().contains('underwriting') ||
                recentPch.VRNA__Description__c.toLowerCase().contains('uw'));
            if (isUwReason || isUwDesc) {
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
}
