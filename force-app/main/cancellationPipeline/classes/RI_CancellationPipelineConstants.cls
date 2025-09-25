/**
 * @description       : Constants class for Cancellation Pipeline
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 09-16-2025
 * @last modified by  : Ranjan Koirala
 **/
public class RI_CancellationPipelineConstants {
    /**
     * @description List of valid policy statuses for cancellation pipeline
     */
    public static final List<String> VALID_STATUSES = new List<String>{
        'Flat Cancelled',
        'Cancelled',
        'Pending Cancellation',
        'Not Written (Not Sold)',
        'New',
        'Renewal',
        ''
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
     * @description List of valid cancellation reasons for cancellation pipeline
     */
    public static final List<String> VALID_CANCELLATION_REASONS = new List<String>{
        'Broker of Record Change',
        'Insured\'s Request',
        'Underwriting Reasons',
        'Non-Payment',
        'AOR',
        'Other',
        'Rewritten',
        'Not Taken'
    };

    /**
     * @description List of valid tag types for cancellation pipeline tags, ordered by priority
     */
    public static final List<String> VALID_TAG_TYPES = new List<String>{
        'Not Started',
        'In Progress',
        'Saved',
        'Lost'
    };

    /**
     * @description List of valid type filters for cancellation pipeline
     */
    public static final List<String> VALID_TYPE_FILTERS = new List<String>{
        'Non-Payment',
        'Underwriting',
        'Insured Request',
        'AOR / BOR',
        'Others'
    };

    /**
     * @description List of valid client tier filters
     */
    public static final List<String> VALID_CLIENT_TIERS = new List<String>{ 'Platinum', 'Diamond', 'Gold', 'Silver' };

    /**
     * @description List of valid billing type filters
     */
    public static final List<String> VALID_BILLING_TYPES = new List<String>{ 'Direct', 'Agency Billed', 'Broker' };

    /**
     * @description List of valid cancellation date filters
     */
    public static final List<String> VALID_CANCELLATION_DATE_FILTERS = new List<String>{
        'Last 30 Days',
        'Last 7 Days',
        'Next 7 Days',
        'Next 30 Days'
    };

    /**
     * @description List of valid term filters for cancellation pipeline
     */
    public static final List<String> VALID_TERM_FILTERS = new List<String>{
        'NB - First 90 days',
        'Renewal - First 90 days'
    };

    /**
     * @description List of valid paymode filters for cancellation pipeline
     */
    public static final List<String> VALID_PAYMODE_FILTERS = new List<String>{ 'Manual', 'Autopay' };

    /**
     * @description Query fields for cancellation pipeline
     */
    public static final String POLICY_QUERY_FIELDS =
        'Id, Name, VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Cancellation_Date__c, VRNA__Policy_Type__c, ' +
        'Lost_Reason__c, Risk_Category__c, VRNA__Initial_Premium_Amount__c, Latest_Cancellation_Reason__c, ' +
        'VRNA__Account__c, VRNA__Account__r.Name, VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone, VRNA__Account__r.Customer_Tier__c, ' +
        'VRNA__Primary_Producer__r.Name, VRNA__Billing_Company__r.Name, VRNA__Billing_Company__r.Carrier_Portal_URL__c, ' +
        'VRNA__Superseded_By__r.VRNA__Billing_Company__r.Name, VRNA__Superseded_By__r.VRNA__Billing_Company__r.Carrier_Portal_URL__c, ' +
        'VRNA__Superseded_By__r.VRNA__Policy_Number__c, VRNA__Superseded_By__r.Name, VRNA__Superseded_By__r.VRNA__Expiration_Date__c, ' +
        'Cancellation_Tag__c, Superseded_By_Deep_Link__c, VRNA__Superseded_By__r.VRNA__Status__c, VRNA__Superseded_By__r.CCV_Policy__c, ' +
        'VRNA__Billing_Type__c, VRNA__Account_Manager__c, VRNA__Superseded_By__r.Id, VRNA__Policy_Issuing_State_picklist__c, ' +
        'VRNA__Agency_Business_Type__c, Days_Between_Effective_and_Cancellation__c, VRNA__Expiration_Date__c, VRNA__Department__c, ' +
        'VRNA__Policy_Number__c, VRNA__Branch__c, Customer_Service_Representative__c, Customer_Service_Representative__r.Name, Pay_Mode__c';

    /**
     * @description Mapping from UI Type filters to actual Latest_Cancellation_Reason__c values
     */
    public static final Map<String, List<String>> TYPE_TO_REASON_MAP = new Map<String, List<String>>{
        'Non-Payment' => new List<String>{ 'Non-Payment' },
        'Underwriting' => new List<String>{ 'Underwriting Reasons' },
        'Insured Request' => new List<String>{ 'Insured\'s Request' },
        'AOR / BOR' => new List<String>{ 'AOR', 'Broker of Record Change' },
        'Others' => new List<String>{ 'Other', 'Rewritten', 'Not Taken' }
    };

    /**
     * @description Mapping from UI Billing Type to actual field values
     */
    public static final Map<String, String> BILLING_TYPE_MAP = new Map<String, String>{
        'Direct' => 'Direct',
        'Agency Billed' => 'Agency',
        'Broker' => 'Broker'
    };
}
