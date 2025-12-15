/**
 * @description Data Transfer Object for Lead Bank Pipeline query parameters
 * @author Lead Bank Team
 * @group Lead Bank
 */
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_LeadBankPipelineExtractorDto {
    /** @description Pagination limit size */
    @AuraEnabled
    public Integer limitSize { get; set; }
    /** @description Pagination offset size */
    @AuraEnabled
    public Integer offsetSize { get; set; }
    /** @description Search term for filtering records */
    @AuraEnabled
    public String searchTerm { get; set; }
    /** @description Effective date filter start date (YYYY-MM-DD format) */
    @AuraEnabled
    public String effectiveDateFromFilter { get; set; }
    /** @description Effective date filter end date (YYYY-MM-DD format) */
    @AuraEnabled
    public String effectiveDateToFilter { get; set; }
    /** @description Added date filter start date (YYYY-MM-DD format) */
    @AuraEnabled
    public String addedDateFromFilter { get; set; }
    /** @description Added date filter end date (YYYY-MM-DD format) */
    @AuraEnabled
    public String addedDateToFilter { get; set; }
    /** @description List of Line of Business filter values */
    @AuraEnabled
    public List<String> lobFilter { get; set; }
    /** @description List of risk state filter values */
    @AuraEnabled
    public List<String> riskStateFilter { get; set; }
    /** @description List of tag filter values */
    @AuraEnabled
    public List<String> tagFilter { get; set; }
    /** @description List of status filter values */
    @AuraEnabled
    public List<String> statusFilter { get; set; }
    /** @description List of department filter values */
    @AuraEnabled
    public List<String> departmentFilter { get; set; }
    /** @description Field name to sort by */
    @AuraEnabled
    public String sortBy { get; set; }
    /** @description Sort direction (ASC or DESC) */
    @AuraEnabled
    public String sortDirection { get; set; }

    /** @description Ownership filter value ('assigned', 'unassigned', 'claimed') */
    @AuraEnabled
    public String ownership { get; set; }
    /** @description List of status values for filtering */
    @AuraEnabled
    public List<String> statuses { get; set; }

    /**
     * @description Default constructor initializes default values
     */
    public RI_LeadBankPipelineExtractorDto() {
        this.tagFilter = new List<String>();
        this.statuses = new List<String>(); // ADD THIS
        this.lobFilter = new List<String>();
        this.riskStateFilter = new List<String>();
        this.statusFilter = new List<String>();
        this.departmentFilter = new List<String>();
        this.sortBy = 'CreatedDate';
        this.sortDirection = 'DESC';
    }
}
