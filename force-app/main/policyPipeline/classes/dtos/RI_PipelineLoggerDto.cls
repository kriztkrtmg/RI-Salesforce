/**
 * @description       : Logger DTO
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 06-17-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_PipelineLoggerDto {
    @AuraEnabled
    public String action { get; set; }
    @AuraEnabled
    public String recordId { get; set; }
    @AuraEnabled
    public String policyId { get; set; }
    @AuraEnabled
    public String sObjectType { get; set; }
    @AuraEnabled
    public String apiPath { get; set; }
    @AuraEnabled
    public String status { get; set; }
    @AuraEnabled
    public String description { get; set; }
}