/**
 * @description       : Data Transfer Object for Renewal Pipeline Extractor parameters
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-07-2025
 * @last modified by  : Sumee
**/
@SuppressWarnings( 'PMD.ExcessivePublicCount' )
public class RI_RenewalPipelineExtractorDto  {
    @AuraEnabled public Integer limitSize { get; set; }
    @AuraEnabled public Integer offsetSize { get; set; }

    @AuraEnabled public String searchTerm { get; set; }

    @AuraEnabled public String[] tagFilter { get; set; }
    @AuraEnabled public String[] lobFilter { get; set; }
    @AuraEnabled public String[] statusFilter { get; set; }

    @AuraEnabled public String addedDateFromFilter { get; set; }
    @AuraEnabled public String addedDateToFilter { get; set; }

    @AuraEnabled public String expirationDateFromFilter { get; set; }
    @AuraEnabled public String expirationDateToFilter { get; set; }

    @AuraEnabled public String effectiveDateFromFilter { get; set; }
    @AuraEnabled public String effectiveDateToFilter { get; set; }

    @AuraEnabled public String initialPremiumMinimumFilter { get; set; }
    @AuraEnabled public String initialPremiumMaximumFilter { get; set; }
}