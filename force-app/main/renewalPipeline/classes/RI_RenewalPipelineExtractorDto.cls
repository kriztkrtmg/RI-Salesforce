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
     * @description List of selected lines of business for filtering
     */
    @AuraEnabled
    public List<String> lobFilter { get; set; }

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
    public RI_RenewalPipelineExtractorDto() {
        this.quickFilters = new Map<String, List<String>>();
        this.billingCompanyFilter = new List<BillingCompanyFilter>();
        this.lobFilter = new List<String>();
        this.primaryProducerFilter = new List<PrimaryProducerFilter>();
        this.accountManagerFilter = new List<AccountManagerFilter>();
    }
}
