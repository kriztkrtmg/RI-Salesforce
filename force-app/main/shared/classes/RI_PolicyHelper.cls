@TestVisible
public with sharing class RI_PolicyHelper{
    public static final String WRITTEN_COMMERCIAL = 'Written_P_and_C';
    public static final String REMARKET_COMMERCIAL = 'Remarket_P_C';
    public static final String WRITTEN_PL = 'Written_PL';
    public static final String REMARKET_PL = 'Remarket_PL';
    private static final Map<String, RecordTypeInfo> POLICY_RECORD_TYPE_INFOS = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName();
    public static final Map<String, Id> PL_TO_RTID = new Map<String, Id>{ REMARKET_COMMERCIAL => POLICY_RECORD_TYPE_INFOS.get(REMARKET_COMMERCIAL).getRecordTypeId(), WRITTEN_COMMERCIAL => POLICY_RECORD_TYPE_INFOS.get(WRITTEN_COMMERCIAL).getRecordTypeId(), REMARKET_PL => POLICY_RECORD_TYPE_INFOS.get(REMARKET_PL).getRecordTypeId(), WRITTEN_PL => POLICY_RECORD_TYPE_INFOS.get(WRITTEN_PL).getRecordTypeId() };
    public static VRNA__Policy__c getPolicyClonedForRemarket(VRNA__Policy__c originalPolicy){
        String finalRecordTypeId;
        if (originalPolicy.RecordTypeId == PL_TO_RTID.get(WRITTEN_COMMERCIAL)){
            finalRecordTypeId = PL_TO_RTID.get(REMARKET_COMMERCIAL);
        } else if (originalPolicy.RecordTypeId == PL_TO_RTID.get(WRITTEN_PL)){
            finalRecordTypeId = PL_TO_RTID.get(REMARKET_PL);
        }

        VRNA__Policy__c clonedPolicy = originalPolicy.clone(false, true, false, false);
        clonedPolicy.RecordTypeId = finalRecordTypeId;
        clonedPolicy.VRNA__Effective_Date__c = originalPolicy.VRNA__Expiration_Date__c;
        if (originalPolicy.VRNA__Expiration_Date__c != null){
            clonedPolicy.VRNA__Expiration_Date__c = originalPolicy.VRNA__Expiration_Date__c.addDays(31);
        }
        clonedPolicy.VRNA__Prior_Expired_Policy__c = originalPolicy.Id;
        clonedPolicy.OwnerId = originalPolicy.OwnerId;
        clonedPolicy.VRNA__Status__c = 'Pre-Renewal Meeting';
        clonedPolicy.VRNA__Policy_Issuing_State_picklist__c = originalPolicy.VRNA__Policy_Issuing_State_picklist__c ;
        clonedPolicy.VRNA__Department__c = originalPolicy.VRNA__Department__c ;
        
        return clonedPolicy;
    }

}