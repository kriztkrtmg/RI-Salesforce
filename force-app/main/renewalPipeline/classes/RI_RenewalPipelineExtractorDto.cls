/**
 * @description       : Data Transfer Object for Renewal Pipeline Extractor parameters
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-07-2025
 * @last modified by  : Sumee
**/
public class RI_RenewalPipelineExtractorDto  {
    @AuraEnabled public Integer limitSize { get; set; }
    @AuraEnabled public Integer offsetSize { get; set; }

    @AuraEnabled String searchTerm { get; set; }

    @AuraEnabled String[] tagFilter { get; set; }
    @AuraEnabled String[] lobFilter { get; set; }
    @AuraEnabled String[] statusFilter { get; set; }

    @AuraEnabled String addedDateFromFilter { get; set; }
    @AuraEnabled String addedDateToFilter { get; set; }

    @AuraEnabled String expirationDateFromFilter { get; set; }
    @AuraEnabled String expirationDateToFilter { get; set; }

    @AuraEnabled String effectiveDateFromFilter { get; set; }
    @AuraEnabled String effectiveDateToFilter { get; set; }

    @AuraEnabled String initialPremiumMinimumFilter { get; set; }
    @AuraEnabled String initialPremiumMaximumFilter { get; set; }
}