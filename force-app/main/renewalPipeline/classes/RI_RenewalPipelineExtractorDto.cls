/**
 * @description       : Data Transfer Object for Renewal Pipeline Extractor parameters
 * @author            : Sumee
 * @group             :
 * @last modified on  : 07-21-2025
 * @last modified by  : Sumee
 **/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_RenewalPipelineExtractorDto {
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
     * @description Map of quick filter categories (Stage, Tag, Risk Flag, Risk Category) to their selected values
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
     * @description Start date for expiration date range filter (in YYYY-MM-DD format)
     */
    @AuraEnabled
    public String expirationDateFromFilter { get; set; }

    /**
     * @description End date for expiration date range filter (in YYYY-MM-DD format)
     */
    @AuraEnabled
    public String expirationDateToFilter { get; set; }

    /**
     * @description Start date for follow up date range filter (in YYYY-MM-DD format)
     */
    @AuraEnabled
    public String followUpDateFromFilter { get; set; }

    /**
     * @description End date for follow up date range filter (in YYYY-MM-DD format)
     */
    @AuraEnabled
    public String followUpDateToFilter { get; set; }

    /**
     * @description Spotlight Smart Filter key. Maps to Spotlight_Filter__mdt.Filter_Key__c.
     * When set, RI_RenewalPipelineSpotlightPredicate.buildPredicate is AND-combined
     * with existing filters in QueryService.
     */
    @AuraEnabled
    public String spotlightFilterKey { get; set; }

    /**
     * @description Support Type filter values ('Quote Assist', 'Referral Handoff')
     */
    @AuraEnabled
    public List<String> supportTypeFilter { get; set; }

    /**
     * @description List of selected lines of business for filtering
     */
    @AuraEnabled
    public List<String> lobFilter { get; set; }

    /**
     * @description Field to sort by (e.g., 'Name', 'VRNA__Expiration_Date__c')
     */
    @AuraEnabled
    public String sortBy { get; set; }

    /**
     * @description Sort direction: 'ASC' or 'DESC'
     */
    @AuraEnabled
    public String sortDirection { get; set; }

    /**
     * @description List of selected branch filters for filtering
     */
    @AuraEnabled
    public List<BranchFilter> branchFilter { get; set; }

    /**
     * @description List of selected department filters for filtering
     */
    @AuraEnabled
    public List<DepartmentFilter> departmentFilter { get; set; }

    /**
     * @description List of selected CSR filters for filtering
     */
    @AuraEnabled
    public List<CSRFilter> csrFilter { get; set; }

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
     * @description Inner class to represent branch filter data
     */
    public class BranchFilter {
        /**
         * @description The branch value
         */
        @AuraEnabled
        public String value { get; set; }

        /**
         * @description The branch label
         */
        @AuraEnabled
        public String label { get; set; }
    }

    /**
     * @description Inner class to represent department filter data
     */
    public class DepartmentFilter {
        /**
         * @description The department value
         */
        @AuraEnabled
        public String value { get; set; }

        /**
         * @description The department label
         */
        @AuraEnabled
        public String label { get; set; }
    }

    /**
     * @description Inner class to represent CSR filter data
     */
    public class CSRFilter {
        /**
         * @description The Salesforce ID of the CSR User
         */
        @AuraEnabled
        public String id { get; set; }

        /**
         * @description The name of the CSR User
         */
        @AuraEnabled
        public String name { get; set; }
    }

    /**
     * @description Constructor to initialize the quickFilters map and other collections
     */
    public RI_RenewalPipelineExtractorDto() {
        this.quickFilters = new Map<String, List<String>>();
        this.billingCompanyFilter = new List<BillingCompanyFilter>();
        this.lobFilter = new List<String>();
        this.primaryProducerFilter = new List<PrimaryProducerFilter>();
        this.accountManagerFilter = new List<AccountManagerFilter>();
        this.branchFilter = new List<BranchFilter>();
        this.departmentFilter = new List<DepartmentFilter>();
        this.csrFilter = new List<CSRFilter>();
        this.sortBy = 'VRNA__Expiration_Date__c'; // Default sort field (current policy)
        this.sortDirection = 'ASC'; // Default sort direction
    }
}
