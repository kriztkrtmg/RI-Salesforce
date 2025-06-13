/**
 * @description       : Data Transfer Object for Renewal Pipeline Extractor parameters
 * @author            : Sumee
 * @group             :
 * @last modified on  : 05-07-2025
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
     * @description Constructor to initialize the quickFilters map
     */
    public RI_RenewalPipelineExtractorDto() {
        this.quickFilters = new Map<String, List<String>>();
    }
}
