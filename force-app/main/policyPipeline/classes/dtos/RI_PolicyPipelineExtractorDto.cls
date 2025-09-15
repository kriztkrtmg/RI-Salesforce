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
     * @description The LOBs to filter policies
     * @type String[]
     */
    @AuraEnabled
    public String[] lobFilter { get; set; }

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
     * @description Flag to indicate if sorting was initiated by user interaction
     * @type Boolean
     */
    @AuraEnabled
    public Boolean isUserInitiatedSort { get; set; }

    /**
     * @description Constructor to initialize default values
     */
    public RI_PolicyPipelineExtractorDto() {
        this.sortBy = 'Tag_Priority__c'; // Default sort field
        this.sortDirection = 'ASC'; // Default sort direction
        this.isUserInitiatedSort = false; // Default to false (initial load)
    }
}
