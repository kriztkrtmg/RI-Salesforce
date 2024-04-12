/**
 * Deals with the Downloaded Policy.
 */
@SuppressWarnings('PMD.AvoidHardcodingId')
public with sharing class RI_Policy_downloadedPolicyHandler {
    public static final String POLICY_STATUS_RENEWAL = 'Renewal';
    //@TODO: identify what to use to identify the VERUNA_ADMIN_USER_ID PMD is giving error to avoid hard coding ID.
    public static final String VERUNA_ADMIN_USER_ID = '005Hn00000I2a8LIAR';
    public static final String POLICY_STATUS_PAYMENT_PENDING = 'Payment Pending';

    // Map for Written to Remarket recordType
    private final Map<Id, Id> writtenToRemarketRecordTypeMap = new Map<Id, Id>{
        recordTypeIdOf('Written_Benefits') => recordTypeIdOf('Remarket_Basic_Benefits'),
        recordTypeIdOf('Written_P_and_C') => recordTypeIdOf('Remarket_P_C'),
        recordTypeIdOf('Written_CL_PL_LOB') => recordTypeIdOf('Remarket_P_C_LOB'),
        recordTypeIdOf('Written_PL') => recordTypeIdOf('Remarket_PL'),
        recordTypeIdOf('Written_PL_LOB') => recordTypeIdOf('Remarket_PL_LOB')
    };

    List<VRNA__Policy__c> newPolicyList;
    Map<Id, VRNA__Policy__c> oldPolicyMap;

    public RI_Policy_downloadedPolicyHandler(List<VRNA__Policy__c> newPolicyList, Map<Id, VRNA__Policy__c> oldPolicyMap) {
        this.newPolicyList = newPolicyList;
        this.oldPolicyMap = oldPolicyMap;
    }

    public void processDownloadedRenewal() {
        if (Trigger.isInsert || Trigger.isUpdate) {
            for (VRNA__Policy__c policy : newPolicyList) {
                checkCriteriaToUpdateStatusToPendingPaymentAndUpdate(policy);
            }
        }
    }
    
    private void checkCriteriaToUpdateStatusToPendingPaymentAndUpdate(VRNA__Policy__c policy) {
        Account issuingCarrier = policy.VRNA__Issuing_Carrier__r;
        
        boolean criteriaPassed = POLICY_STATUS_RENEWAL.equalsIgnoreCase(policy.VRNA__Status__c) &&
                                 VERUNA_ADMIN_USER_ID.equals(policy.LastModifiedById) &&
                                 issuingCarrier != null &&
                                 issuingCarrier.Download_Enabled__c &&
                                 !issuingCarrier.Bypass_Pending_Payment_on_Downloads__c;
                
        if (criteriaPassed) {
            policy.RecordTypeId = writtenToRemarketRecordTypeMap.get(policy.RecordTypeId);
            policy.VRNA__Status__c = POLICY_STATUS_PAYMENT_PENDING;
        }
    }
    
    private Id recordTypeIdOf(String developerName) {
        return SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName().get(developerName).getRecordTypeId();
    }
}
