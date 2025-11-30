@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_LeadBankPipelineExtractorDto {
    @AuraEnabled
    public Integer limitSize { get; set; }
    @AuraEnabled
    public Integer offsetSize { get; set; }
    @AuraEnabled
    public String searchTerm { get; set; }
    @AuraEnabled
    public String effectiveDateFromFilter { get; set; }
    @AuraEnabled
    public String effectiveDateToFilter { get; set; }
    @AuraEnabled
    public String addedDateFromFilter { get; set; }
    @AuraEnabled
    public String addedDateToFilter { get; set; }
    @AuraEnabled
    public List<String> lobFilter { get; set; }
    @AuraEnabled
    public List<String> riskStateFilter { get; set; }
    @AuraEnabled
    public List<String> tagFilter { get; set; }
    @AuraEnabled
    public List<String> statusFilter { get; set; }
    @AuraEnabled
    public String sortBy { get; set; }
    @AuraEnabled
    public String sortDirection { get; set; }

    // ADD THESE TWO MISSING PROPERTIES:
    @AuraEnabled
    public String ownership { get; set; } // 'assigned', 'unassigned', 'claimed'
    @AuraEnabled
    public List<String> statuses { get; set; } // Status filter

    public RI_LeadBankPipelineExtractorDto() {
        this.tagFilter = new List<String>();
        this.statuses = new List<String>(); // ADD THIS
        this.lobFilter = new List<String>();
        this.riskStateFilter = new List<String>();
        this.statusFilter = new List<String>();
        this.sortBy = 'CreatedDate';
        this.sortDirection = 'DESC';
    }
}
