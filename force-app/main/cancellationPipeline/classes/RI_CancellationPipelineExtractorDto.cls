/**
 * @description       : Data Transfer Object for Cancellation Pipeline Extractor parameters
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 05-07-2025
 * @last modified by  : Sankalpa KC
**/

 public class RI_CancellationPipelineExtractorDto  {
    @AuraEnabled  Integer limitSize { get; set; }
    @AuraEnabled  Integer offsetSize { get; set; }

    @AuraEnabled  String searchTerm { get; set; }

    @AuraEnabled  String[] tagFilter { get; set; }
    @AuraEnabled  String[] lobFilter { get; set; }
    @AuraEnabled  String[] statusFilter { get; set; }


    @AuraEnabled  String addedDateFromFilter { get; set; }
    @AuraEnabled  String addedDateToFilter { get; set; }


    @AuraEnabled  String expirationDateFromFilter { get; set; }
    @AuraEnabled  String expirationDateToFilter { get; set; }


    @AuraEnabled  String effectiveDateFromFilter { get; set; }
    @AuraEnabled  String effectiveDateToFilter { get; set; }

    @AuraEnabled  String cancellationDateFromFilter { get; set; }
    @AuraEnabled  String cancellationDateToFilter { get; set; }


    @AuraEnabled  String initialPremiumMinimumFilter { get; set; }
    @AuraEnabled  String initialPremiumMaximumFilter { get; set; }


}