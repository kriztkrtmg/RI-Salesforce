/**
 * @description       : Constants class for Policy Pipeline
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 10-06-2025
 * @last modified by  : Ranjan Koirala
 **/
public class RI_PolicyPipelineConstants {
    /**
     * @description List of valid policy statuses for pipeline
     */
    public static final List<String> VALID_STATUSES = new List<String>{
        'Pre-Qualification',
        'Quoting',
        'Submission to Carrier(s)',
        'Proposal',
        'Pending',
        'Not Written (Not Sold)',
        'New'
    };

    /**
     * @description List of valid record types for pipeline
     */
    public static final List<String> VALID_RECORD_TYPES = new List<String>{
        'Prospective_PL',
        'Prospective_P_C',
        'Prospective_Basic_Benefits'
    };

    /**
     * @description List of valid record types for written policies (recently sold)
     */
    public static final List<String> VALID_WRITTEN_RECORD_TYPES = new List<String>{
        'Written_PL',
        'Written_P_and_C',
        'Written_Benefits'
    };

    /**
     * @description List of valid tag types for policy tags, ordered by priority
     */
    public static final List<String> VALID_TAG_TYPES = new List<String>{
        'Fresh',
        'Cross-sell',
        'Follow-up',
        'Win-back',
        'Late',
        'New'
        // 'Recently Sold'
    };

    /**
     * @description Query fields for policy pipeline
     */
    public static final String POLICY_QUERY_FIELDS =
        'Id, CreatedDate, Name, VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Target_Premium__c, ' +
        'VRNA__Initial_Premium_Amount__c, VRNA__Account__c, VRNA__Account__r.Id, VRNA__Account__r.Name, VRNA__Account__r.VRNA__Referral_Source__c,' +
        'VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone, Tag__c, VRNA__Expiration_Date__c, ' +
        'VRNA__Policy_Type__c, VRNA__Department__c, VRNA__Branch__c, VRNA__Policy_Issuing_State_picklist__c, VRNA__House__c, VRNA__Agency_Business_Type__c, VRNA__Account__r.Partner__c, VRNA__Account__r.Partner__r.Name, ' +
        'VRNA__Primary_Producer__r.Name, VRNA__Primary_Producer__c, VRNA__Account_Manager__r.Name, VRNA__Account_Manager__c, Policy_Identifier_Tag__c, ' +
        'NB_Policy_Follow_Up_Date__c, NB_Policy_Follow_Up_Reason__c, NB_Policy_Follow_Up_Notes__c, ' +
        'Support_Type__c, VRNA__Sub_Producer__r.Name, VRNA__Sub_Producer__c';
}
