/**
 * @description       : Data Transfer Object for Policy Pipeline Extractor parameters
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 06-03-2025
 * @last modified by  : Sankalpa KC
 **/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_PolicyPipelineExtractorDto {
    /**
     * @description The number of policies to return
     * @type Integer
     */
    @AuraEnabled
    public Integer limitSize { get; set; }

    /**
     * @description The agency business type to filter policies
     * @type List<String>
     */
    @AuraEnabled
    public List<String> agencyBusinessTypeFilter { get; set; }

    /**
     * @description The lead source to filter policies
     * @type List<String>
     */
    @AuraEnabled
    public List<String> leadSourceFilter { get; set; }

    /**
     * @description The partner to filter policies
     * @type List<ReferralPartnerFilter>
     */
    @AuraEnabled
    public List<ReferralPartnerFilter> referralPartnerFilter { get; set; }

    /**
     * @description The offset to use for pagination
     * @type Integer
     */
    @AuraEnabled
    public Integer offsetSize { get; set; }

    /**
     * @description The search term to filter policies
     * @type String
     */
    @AuraEnabled
    public String searchTerm { get; set; }

    /**
     * @description The tags to filter policies
     * @type String[]
     */
    @AuraEnabled
    public String[] tagFilter { get; set; }

    /**
     * @description The statuses to filter policies
     * @type String[]
     */
    @AuraEnabled
    public String[] statusFilter { get; set; }

    /**
     * @description The added date from to filter policies
     * @type String
     */
    @AuraEnabled
    public String addedDateFromFilter { get; set; }

    /**
     * @description The added date to to filter policies
     * @type String
     */
    @AuraEnabled
    public String addedDateToFilter { get; set; }

    /**
     * @description The expiration date from to filter policies
     * @type String
     */
    @AuraEnabled
    public String expirationDateFromFilter { get; set; }

    /**
     * @description The expiration date to to filter policies
     * @type String
     */
    @AuraEnabled
    public String expirationDateToFilter { get; set; }

    /**
     * @description The effective date from to filter policies
     * @type String
     */
    @AuraEnabled
    public String effectiveDateFromFilter { get; set; }

    /**
     * @description The effective date to to filter policies
     * @type String
     */
    @AuraEnabled
    public String effectiveDateToFilter { get; set; }

    /**
     * @description The initial premium minimum to filter policies
     * @type String
     */
    @AuraEnabled
    public String initialPremiumMinimumFilter { get; set; }

    /**
     * @description The initial premium maximum to filter policies
     * @type String
     */
    @AuraEnabled
    public String initialPremiumMaximumFilter { get; set; }

    /**
     * @description Field to sort by (e.g., 'Name', 'Tag_Priority__c', 'VRNA__Added_Date__c')
     * @type String
     */
    @AuraEnabled
    public String sortBy { get; set; }

    /**
     * @description Sort direction: 'ASC' or 'DESC'
     * @type String
     */
    @AuraEnabled
    public String sortDirection { get; set; }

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
     * @description Policy Identifier Tag filter (e.g., Anchor, CrossSell, Winback)
     */
    @AuraEnabled
    public List<String> policyIdentifierTagFilter { get; set; }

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
     * @description List of selected sub-producer filters for filtering
     */
    @AuraEnabled
    public List<SubProducerFilter> subProducerFilter { get; set; }

    /**
     * @description List of selected lines of business for filtering
     */
    @AuraEnabled
    public List<String> lobFilter { get; set; }

    /**
     * @description Support Type filter values ('Quote Assist', 'Referral Handoff')
     * filters by Support_Type__c
     */
    @AuraEnabled
    public List<String> supportTypeFilter { get; set; }

    /**
     * @description Due bucket filter values ('Due Today', 'Overdue', 'Future Due')
     * filters by NB_Policy_Follow_Up_Date__c
     */
    @AuraEnabled
    public List<String> dueBucketFilter { get; set; }

    /**
     * @description Start date for follow-up date range filter (NB_Policy_Follow_Up_Date__c)
     */
    @AuraEnabled
    public String followUpDateFromFilter { get; set; }

    /**
     * @description End date for follow-up date range filter (NB_Policy_Follow_Up_Date__c)
     */
    @AuraEnabled
    public String followUpDateToFilter { get; set; }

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
     * @description Inner class to represent sub-producer filter data
     */
    public class SubProducerFilter {
        /**
         * @description The Salesforce ID of the sub-producer Account
         */
        @AuraEnabled
        public String id { get; set; }

        /**
         * @description The name of the sub-producer Account
         */
        @AuraEnabled
        public String name { get; set; }
    }

    /**
     * @description Inner class to represent referral partner filter data
     */
    public class ReferralPartnerFilter {
        /**
         * @description The Salesforce ID of the referral partner Account
         */
        @AuraEnabled
        public String id { get; set; }

        /**
         * @description The name of the referral partner Account
         */
        @AuraEnabled
        public String name { get; set; }
    }

    /**
     * @description Spotlight Smart Filter key. Maps to Spotlight_Filter__mdt.Filter_Key__c.
     * When set, RI_PolicyPipelineSpotlightPredicate.buildPredicate is AND-combined
     * with existing filters by RI_PolicyPipelineFilterBuilder.
     */
    @AuraEnabled
    public String spotlightFilterKey { get; set; }

    /**
     * @description Constructor to initialize default values
     */
    public RI_PolicyPipelineExtractorDto() {
        this.sortBy = 'Tag_Priority__c'; // Default sort field
        this.sortDirection = 'ASC'; // Default sort direction
        this.billingCompanyFilter = new List<BillingCompanyFilter>();
        this.primaryProducerFilter = new List<PrimaryProducerFilter>();
        this.accountManagerFilter = new List<AccountManagerFilter>();
        this.branchFilter = new List<BranchFilter>();
        this.departmentFilter = new List<DepartmentFilter>();
        this.csrFilter = new List<CSRFilter>();
        this.subProducerFilter = new List<SubProducerFilter>();
        this.lobFilter = new List<String>();
    }
}
