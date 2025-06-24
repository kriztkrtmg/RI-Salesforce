/**
 * @description       : Data Transfer Object for Cancellation Pipeline Extractor parameters
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 05-07-2025
 * @last modified by  : Sankalpa KC
 **/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_CancellationPipelineExtractorDto {
    @AuraEnabled
    public Integer limitSize { get; set; }
    @AuraEnabled
    public Integer offsetSize { get; set; }

    @AuraEnabled
    public String searchTerm { get; set; }

    @AuraEnabled
    public String[] tagFilter { get; set; }
    @AuraEnabled
    public String[] lobFilter { get; set; }
    @AuraEnabled
    public String[] statusFilter { get; set; }

    @AuraEnabled
    public String addedDateFromFilter { get; set; }
    @AuraEnabled
    public String addedDateToFilter { get; set; }

    @AuraEnabled
    public String expirationDateFromFilter { get; set; }
    @AuraEnabled
    public String expirationDateToFilter { get; set; }

    @AuraEnabled
    public String effectiveDateFromFilter { get; set; }
    @AuraEnabled
    public String effectiveDateToFilter { get; set; }

    @AuraEnabled
    public String cancellationDateFromFilter { get; set; }
    @AuraEnabled
    public String cancellationDateToFilter { get; set; }

    @AuraEnabled
    public String initialPremiumMinimumFilter { get; set; }
    @AuraEnabled
    public String initialPremiumMaximumFilter { get; set; }
}
