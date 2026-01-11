/**
 * @description       : Constants class for Renewal Pipeline
 * @author            : Sumee
 * @group             :
 * @last modified on  : 10-27-2025
 * @last modified by  : Ranjan Koirala
 **/
public class RI_RenewalPipelineConstants {
    /**
     * @description List of valid policy statuses for renewal pipeline
     */
    public static final List<String> VALID_STATUSES = new List<String>{
        'Renewal Prep',
        'Policy Review',
        'Quoting',
        'Submission to Carrier(s)',
        'Proposal',
        'Pending',
        'Renewed',
        'Lost',
        'Non-Renewed'
    };

    /**
     * @description List of statuses for expiring data calculations
     */
    public static final List<String> EXPIRING_STATUSES = new List<String>{
        'Renewal Prep',
        'Policy Review',
        'Quoting',
        'Submission to Carrier(s)',
        'Proposal',
        'Pending',
        'Lost',
        'Non-Renewed'
    };

    /**
     * @description List of valid record types for renewal pipeline
     */
    public static final List<String> VALID_RECORD_TYPES = new List<String>{
        'Remarket_PL',
        'Remarket_P_C',
        'Remarket_Basic_Benefits'
    };

    public static final List<String> VALID_RECORD_TYPES_FOR_EXPIRING_COUNT = new List<String>{
        'Remarket_PL',
        'Remarket_P_C',
        'Remarket_Basic_Benefits',
        'Written_PL',
        'Written_P_and_C',
        'Written_Basic_Benefits'
    };

    /**
     * @description List of valid LOBs for renewal pipeline
     */
    public static final List<String> VALID_LOBS = new List<String>{ 'Personal', 'Commercial', 'Trucking', 'Benefits' };

    /**
     * @description List of valid tag types for renewal tags, ordered by priority
     */
    public static final List<String> VALID_TAG_TYPES = new List<String>{
        'Critical',
        'High Risk',
        'High Premium Value',
        'Post Expiry',
        'Cross Sell Opportunities',
        'Expiring Soon'
    };

    /**
     * @description Query fields for renewal pipeline
     */
    public static final String POLICY_QUERY_FIELDS =
        'Id, Name, VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Expiration_Date__c, VRNA__Policy_Type__c, ' +
        'VRNA__Initial_Premium_Amount__c, VRNA__Superseded_By__c, VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c, VRNA__Policy_Number__c, ' +
        'VRNA__Superseded_By__r.VRNA__Status__c, VRNA__Superseded_By__r.CCV_Policy__c, VRNA__Prior_Expired_Policy__c, ' +
        'VRNA__Prior_Expired_Policy__r.Risk_Category__c, VRNA__Department__c, VRNA__Billing_Company__c, VRNA__Prior_Expired_Policy__r.VRNA__Status__c, ' +
        'VRNA__Prior_Expired_Policy__r.Coverage_Related_Risk__c, VRNA__Prior_Expired_Policy__r.Risk_Profile_Related_Risk__c, VRNA__Prior_Expired_Policy__r.Carrier_Related_Risk__c, ' +
        'VRNA__Prior_Expired_Policy__r.Claims_Related_Risk__c, VRNA__Prior_Expired_Policy__r.Documents_Related_Risk__c, VRNA__Prior_Expired_Policy__r.Engagement_Related_Risk__c, ' +
        'VRNA__Prior_Expired_Policy__r.Payment_Related_Risk__c, VRNA__Prior_Expired_Policy__r.People_Related_Risk__c, ' +
        'Carrier_Related_Risk__c, Claims_Related_Risk__c, Coverage_Related_Risk__c, Documents_Related_Risk__c, ' +
        'Engagement_Related_Risk__c, Payment_Related_Risk__c, People_Related_Risk__c, Risk_Profile_Related_Risk__c, VRNA__Account_Manager__c, VRNA__Account_Manager__r.Name, ' +
        'VRNA__Account__c, VRNA__Account__r.Name, VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone, VRNA__Account__r.Customer_Tier__c, ' +
        'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c, VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c, Renewal_Stage__c, ' +
        'VRNA__House__c, VRNA__Prior_Expired_Policy__r.VRNA__Primary_Producer__r.Name, ' +
        'VRNA__Prior_Expired_Policy__r.VRNA__Primary_Producer__c, VRNA__Primary_Producer__r.Name, ' +
        'VRNA__Prior_Expired_Policy__r.VRNA__Account_Manager__c, VRNA__Prior_Expired_Policy__r.VRNA__Account_Manager__r.Name, VRNA__Prior_Expired_Policy__r.VRNA__Current_Annual_Premium__c, ' +
        'VRNA__Prior_Expired_Policy__r.Policy_Summary__c, Comparison_Summary__c, Renewal_Summary_Received__c, ' +
        'VRNA__Billing_Company__r.Name, VRNA__Billing_Company__r.Carrier_Portal_URL__c, Pay_Mode__c, ' +
        'Policy_Follow_Up_Date__c, VRNA__Superseded_By__r.Policy_Follow_Up_Date__c, Policy_Follow_Up_Reason__c, VRNA__Superseded_By__r.Policy_Follow_Up_Reason__c, Policy_Follow_Up_Notes__c';

    /**
     * @description Mapping from UI Stage to actual Status value(s) for SOQL
     */
    public static final Map<String, List<String>> STAGE_TO_STATUS_MAP = new Map<String, List<String>>{
        'Renewal Prep' => new List<String>{ 'Renewal Prep' },
        'Policy Review' => new List<String>{ 'Policy Review' },
        'Quoting' => new List<String>{ 'Quoting' },
        'Submission to Carrier(s)' => new List<String>{ 'Submission to Carrier(s)' },
        'Proposal' => new List<String>{ 'Proposal' },
        'Pending' => new List<String>{ 'Pending' },
        'Renewed' => new List<String>{ 'Renewal' },
        'Lost' => new List<String>{ 'Not Written (Not Sold)', 'Flat Cancelled' },
        'Non-Renewed' => new List<String>{ 'Non-Renewed' }
    };

    /**
     * @description Mapping from UI Stage to record types for SOQL
     */
    public static final Map<String, List<String>> STAGE_TO_RECORDTYPES_MAP = new Map<String, List<String>>{
        'Renewal Prep' => VALID_RECORD_TYPES,
        'Policy Review' => VALID_RECORD_TYPES,
        'Quoting' => VALID_RECORD_TYPES,
        'Submission to Carrier(s)' => VALID_RECORD_TYPES,
        'Proposal' => VALID_RECORD_TYPES,
        'Pending' => VALID_RECORD_TYPES,
        'Renewed' => new List<String>{ 'Written_PL', 'Written_P_and_C', 'Written_Basic_Benefits' },
        'Lost' => new List<String>{ 'Remarket_PL', 'Remarket_P_C', 'Remarket_Basic_Benefits' },
        'Non-Renewed' => new List<String>{ 'Written_PL', 'Written_P_and_C' }
    };

    /**
     * @description Mapping from Status to Banner Category for counter banner
     * Pending: Renewal Prep, Pending, Proposal, Quoting, Submission to Carrier(s), Renewal Quote, Policy Review, No Renewal Shell
     * Renewed: Renewal, New, Pending Cancellation, Rewritten, Non-Renewed
     * Lost: Not Written (Not Sold), Cancelled, Flat Cancelled, Expired
     */
    public static final Map<String, List<String>> BANNER_STATUS_MAP = new Map<String, List<String>>{
        'Pending' => new List<String>{
            'Renewal Prep',
            'Pending',
            'Proposal',
            'Quoting',
            'Submission to Carrier(s)',
            'Renewal Quote',
            'Policy Review',
            'No Renewal Shell'
        },
        'Renewed' => new List<String>{ 'Renewal', 'New', 'Pending Cancellation', 'Rewritten', 'Non-Renewed' },
        'Lost' => new List<String>{ 'Not Written (Not Sold)', 'Cancelled', 'Flat Cancelled', 'Expired' }
    };
}
