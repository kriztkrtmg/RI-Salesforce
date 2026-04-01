/**
 * @description       : Data Transfer Object for Quote Assist Pipeline Extractor parameters
 * @author            : Claude
 * @group             : Quote Assist Pipeline
 * @last modified on  : 03-18-2026
 * @last modified by  : Claude
 **/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_QuoteAssistPipelineExtractorDto {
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
     * @description Search term for filtering quote assist records
     */
    @AuraEnabled
    public String searchTerm { get; set; }

    /**
     * @description Map of quick filter categories (Claim Status, Due Bucket, Policy Status, Support Types, Department) to their selected values
     */
    @AuraEnabled
    public Map<String, List<String>> quickFilters { get; set; }

    /**
     * @description Field to sort by (e.g., 'Turnaround_Date__c', 'Name')
     */
    @AuraEnabled
    public String sortBy { get; set; }

    /**
     * @description Sort direction: 'ASC' or 'DESC'
     */
    @AuraEnabled
    public String sortDirection { get; set; }

    /**
     * @description List of selected requestor filters for filtering
     */
    @AuraEnabled
    public List<RequestorFilter> requestorFilter { get; set; }

    /**
     * @description List of selected assignee filters for filtering
     */
    @AuraEnabled
    public List<AssigneeFilter> assigneeFilter { get; set; }

    /**
     * @description List of selected risk state filters for filtering
     */
    @AuraEnabled
    public String[] riskStateFilter { get; set; }

    /**
     * @description Needed by date range filter - start date
     */
    @AuraEnabled
    public String neededByFromFilter { get; set; }

    /**
     * @description Needed by date range filter - end date
     */
    @AuraEnabled
    public String neededByToFilter { get; set; }

    /**
     * @description Target premium minimum filter value
     */
    @AuraEnabled
    public String targetPremiumMinFilter { get; set; }

    /**
     * @description Target premium maximum filter value
     */
    @AuraEnabled
    public String targetPremiumMaxFilter { get; set; }

    /**
     * @description Inner class to represent requestor filter data
     */
    public class RequestorFilter {
        /**
         * @description The Salesforce ID of the requestor
         */
        @AuraEnabled
        public String id { get; set; }

        /**
         * @description The name of the requestor
         */
        @AuraEnabled
        public String name { get; set; }
    }

    /**
     * @description Inner class to represent assignee filter data
     */
    public class AssigneeFilter {
        /**
         * @description The Salesforce ID of the assignee
         */
        @AuraEnabled
        public String id { get; set; }

        /**
         * @description The name of the assignee
         */
        @AuraEnabled
        public String name { get; set; }
    }

    /**
     * @description Constructor to initialize the quickFilters map and other collections
     */
    public RI_QuoteAssistPipelineExtractorDto() {
        this.quickFilters = new Map<String, List<String>>();
        this.requestorFilter = new List<RequestorFilter>();
        this.assigneeFilter = new List<AssigneeFilter>();
        this.riskStateFilter = new List<String>();
        this.sortBy = null;
        this.sortDirection = null;
    }
}
