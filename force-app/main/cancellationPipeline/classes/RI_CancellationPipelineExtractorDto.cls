/**
 * @description       : Data Transfer Object for Cancellation Pipeline Extractor parameters
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 08-05-2025
 * @last modified by  : Kishan
 **/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_CancellationPipelineExtractorDto {
    /**
     * @description Maximum number of records to return for pagination
     */
    @AuraEnabled
    public Integer limitSize { get; set; }

    /**
     * @description Number of records to skip for pagination offset
     */
    @AuraEnabled
    public Integer offsetSize { get; set; }

    /**
     * @description Search term for filtering policies by name, account name, or policy number
     */
    @AuraEnabled
    public String searchTerm { get; set; }

    /**
     * @description Map of quick filter categories (Type, Tag, Client Tier, Billing Type, Cancellation Date) to their selected values
     */
    @AuraEnabled
    public Map<String, List<String>> quickFilters { get; set; }

    /**
     * @description List of selected billing companies for filtering
     */
    @AuraEnabled
    public List<BillingCompanyFilter> billingCompanyFilter { get; set; }

    /**
     * @description Selected primary producer ID for filtering
     */
    @AuraEnabled
    public List<PrimaryProducerFilter> primaryProducerFilter { get; set; }

    /**
     * @description Selected account manager ID for filtering
     */
    @AuraEnabled
    public List<AccountManagerFilter> accountManagerFilter { get; set; }

    /**
     * @description House filter flag
     */
    @AuraEnabled
    public Boolean houseFilter { get; set; }

    /**
     * @description List of line of business filters for policy filtering
     */
    @AuraEnabled
    public String[] lobFilter { get; set; }

    /**
     * @description Start date for expiration date range filter
     */
    @AuraEnabled
    public String expirationDateFromFilter { get; set; }

    /**
     * @description End date for expiration date range filter
     */
    @AuraEnabled
    public String expirationDateToFilter { get; set; }

    /**
     * @description Start date for cancellation date range filter
     */
    @AuraEnabled
    public String cancellationDateFromFilter { get; set; }

    /**
     * @description End date for cancellation date range filter
     */
    @AuraEnabled
    public String cancellationDateToFilter { get; set; }

    /**
     * @description Field to sort by (e.g., 'Name', 'VRNA__Cancellation_Date__c', 'VRNA__Effective_Date__c')
     */
    @AuraEnabled
    public String sortBy { get; set; }

    /**
     * @description Sort direction: 'ASC' or 'DESC'
     */
    @AuraEnabled
    public String sortDirection { get; set; }

    /**
     * @description Inner class to represent billing company filter data
     */
    public class BillingCompanyFilter {
        /**
         * @description The Salesforce ID of the billing company Account
         */
        @AuraEnabled
        public String id { get; set; }

        /**
         * @description The name of the billing company Account
         */
        @AuraEnabled
        public String name { get; set; }
    }

    /**
     * @description Inner class to represent primary producer filter data
     */
    public class PrimaryProducerFilter {
        /**
         * @description The Salesforce ID of the primary producer User
         */
        @AuraEnabled
        public String id { get; set; }

        /**
         * @description The name of the primary producer User
         */
        @AuraEnabled
        public String name { get; set; }
    }

    /**
     * @description Inner class to represent account manager filter data
     */
    public class AccountManagerFilter {
        /**
         * @description The Salesforce ID of the account manager User
         */
        @AuraEnabled
        public String id { get; set; }

        /**
         * @description The name of the account manager User
         */
        @AuraEnabled
        public String name { get; set; }
    }

    /**
     * @description Constructor to initialize the quickFilters map and other collections
     */
    public RI_CancellationPipelineExtractorDto() {
        this.quickFilters = new Map<String, List<String>>();
        this.billingCompanyFilter = new List<BillingCompanyFilter>();
        this.lobFilter = new List<String>();
        this.primaryProducerFilter = new List<PrimaryProducerFilter>();
        this.accountManagerFilter = new List<AccountManagerFilter>();
        this.sortBy = 'VRNA__Cancellation_Date__c'; // Default sort field
        this.sortDirection = 'ASC'; // Default sort direction
    }
}
