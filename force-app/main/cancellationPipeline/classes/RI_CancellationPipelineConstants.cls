/**
 * @description       : Constants class for Cancellation Pipeline
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 07-28-2025
 * @last modified by  : Sumee
 **/
public class RI_CancellationPipelineConstants {
    /**
     * @description List of valid policy statuses for cancellation pipeline
     */
    public static final List<String> VALID_STATUSES = new List<String>{
        'Flat Cancelled',
        'Cancelled',
        'Pending Cancellation'
    };

    /**
     * @description List of valid record types for cancellation pipeline
     */
    public static final List<String> VALID_RECORD_TYPES = new List<String>{
        'Written_PL',
        'Written_P_and_C',
        'Written_Benefits'
    };

    /**
     * @description List of valid LOBs for cancellation pipeline
     */
    public static final List<String> VALID_LOBS = new List<String>{ 'Personal', 'Commercial', 'Trucking', 'Benefits' };

    /**
     * @description List of valid tag types for cancellation pipeline tags, ordered by priority
     */
    public static final List<String> VALID_TAG_TYPES = new List<String>{
        'Early Cancellation',
        'Notice Received',
        'Engaging',
        'Cancelled',
        'Saved',
        'Lost'
    };

    /**
     * @description Query fields for cancellation pipeline
     */
    public static final String POLICY_QUERY_FIELDS =
        'Id, Name, VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Cancellation_Date__c, ' +
        'Lost_Reason__c, Risk_Category__c, VRNA__Initial_Premium_Amount__c, ' +
        'VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone, VRNA__Account__r.Customer_Tier__c, ' +
        'VRNA__Primary_Producer__r.Name, VRNA__Billing_Company__r.Name, VRNA__Superseded_By__r.VRNA__Billing_Company__r.Name, ' +
        'Cancellation_Tag__c, Superseded_By_Deep_Link__c, VRNA__Superseded_By__r.VRNA__Status__c, VRNA__Superseded_By__r.CCV_Policy__c, ' +
        'VRNA__Policy_Issuing_State_picklist__c, VRNA__Department__c, Creation_Source__c, VRNA__Account__c, VRNA__Policy_Type__c, ' +
        '(SELECT Id, VRNA__Cancellation_Reason__c FROM VRNA__Change_Requests_Endorsements__r WHERE VRNA__Type__c = \'Cancellation\' ORDER BY CreatedDate DESC LIMIT 1)';
}
