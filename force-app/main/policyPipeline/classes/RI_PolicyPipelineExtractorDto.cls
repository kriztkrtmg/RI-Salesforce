/**
 * @description       : Data Transfer Object for Policy Pipeline Extractor parameters
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 05-02-2025
 * @last modified by  : Sankalpa KC
**/

public class RI_PolicyPipelineExtractorDto {
    @AuraEnabled public Integer limitSize { get; set; }
    @AuraEnabled public Integer offsetSize { get; set; }
    @AuraEnabled public String tagFilter { get; set; }
    @AuraEnabled public String searchTerm { get; set; }

}