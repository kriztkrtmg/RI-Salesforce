/**
 * @description       : Constants class for Renewal Pipeline
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-12-2025
 * @last modified by  : Sumee
**/
public class RI_RenewalPipelineConstants {
    
    /**
     * @description List of valid policy statuses for renewal pipeline
     */
    public static final List<String> VALID_STATUSES = new List<String>{
        'New', 'Renewal', 'Non-Renewed', 'Expired'
    };
    
    /**
     * @description List of valid record types for renewal pipeline
     */
    public static final List<String> VALID_RECORD_TYPES = new List<String>{
        'Written_Benefits', 'Written_P_and_C', 'Written_PL'
    };

    /**
     * @description List of valid LOBs for renewal pipeline
     */
    public static final List<String> VALID_LOBS = new List<String>{
        'Personal', 'Commercial', 'Trucking', 'Benefits'
    };

    /**
     * @description List of valid tag types for renewal tags, ordered by priority
     */
    public static final List<String> VALID_TAG_TYPES = new List<String>{
        'Critical', 'High Risk', 'High Premium Value', 'Post Expiry', 'Cross Sell Opportunities', 'Expiring Soon'
    };

    /**
     * @description Query fields for renewal pipeline
     */
    public static final String POLICY_QUERY_FIELDS = 
    'Id, Name, VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Expiration_Date__c, ' +
    'VRNA__Initial_Premium_Amount__c, VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c, VRNA__Policy_Number__c, ' +
    'Superseded_By_Deep_Link__c, VRNA__Superseded_By__r.VRNA__Status__c, VRNA__Superseded_By__r.CCV_Policy__c, ' +
    'VRNA__Issuing_Carrier__r.Name, Risk_Category__c, Renewal_Tag__c, VRNA__Department__c, ' +
    'Coverage_Related_Risk__c, Risk_Profile_Related_Risk__c, Carrier_Related_Risk__c, ' +
    'Claims_Related_Risk__c, Documents_Related_Risk__c, Engagement_Related_Risk__c, ' +
    'Payment_Related_Risk__c, People_Related_Risk__c, ' +
    'VRNA__Account__r.Id, VRNA__Account__r.Name, VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone';
}