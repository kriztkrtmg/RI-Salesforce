/**
 * @description Spotlight Smart Filter predicates for the Cancellation Pipeline.
 * Each filter key returns a SOQL WHERE fragment that the QueryService AND-combines with
 * existing base/quick/advanced filters. Filter keys mirror Spotlight_Filter__mdt.Filter_Key__c.
 */
public with sharing class RI_CancellationPipelineSpotlightPred {
    public static final String KEY_NEW_NOTICES_7_DAYS = 'newNotices7Days';
    public static final String KEY_NON_PAYMENT_SAVEABLE = 'nonPaymentSaveable';
    public static final String KEY_UW_CANCELLATION_NO_REMARKET = 'uwCancellationNoRemarket';
    public static final String KEY_CANCELLED_NO_LOST_REASON_90 = 'cancelledNoLostReason90Days';
    public static final String KEY_LOST_FOR_PRICE_30 = 'lostForPrice30Days';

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
                    'AND VRNA__Status__c = \'Pending Cancellation\')';
            }
            when 'nonPaymentSaveable' {
                return '(VRNA__Status__c = \'Pending Cancellation\' ' +
                    'AND Latest_Cancellation_Reason__c = \'Non-Payment\')';
            }
            when 'uwCancellationNoRemarket' {
                return '(Latest_Cancellation_Reason__c = \'Underwriting Reasons\' ' +
                    'AND (Cancellation_Tag__c = null OR Cancellation_Tag__c != \'Remarket Policy\') ' +
                    'AND (' +
                    'VRNA__Status__c = \'Pending Cancellation\' ' +
                    'OR (VRNA__Status__c = \'Cancelled\' ' +
                    'AND VRNA__Cancellation_Date__c = LAST_N_DAYS:90)' +
                    '))';
            }
            when 'cancelledNoLostReason90Days' {
                return '(VRNA__Status__c = \'Cancelled\' ' +
                    'AND Lost_Reason__c = null ' +
                    'AND VRNA__Cancellation_Date__c = LAST_N_DAYS:90)';
            }
            when 'lostForPrice30Days' {
                return '(VRNA__Status__c = \'Cancelled\' ' +
                    'AND Lost_Reason__c = \'Price\' ' +
                    'AND VRNA__Cancellation_Date__c = LAST_N_DAYS:30)';
            }
            when else {
                return null;
            }
        }
    }
}
