/**
 * @description       : Logger DTO
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 06-18-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_PipelineLoggerDto {
    /**
     * @description The action that was performed
     * @type String
     */
    @AuraEnabled
    public String action { get; set; }

    /**
     * @description The ID of the record that was affected
     * @type String
     */
    @AuraEnabled
    public String policyId { get; set; }

    /**
     * @description The type of object that was affected
     * @type String
     */
    @AuraEnabled
    public String sObjectType { get; set; }

    /**
     * @description The API path that was used
     * @type String
     */
    @AuraEnabled
    public String apiPath { get; set; }

    /**
     * @description The status of the action
     * @type String
     */
    @AuraEnabled
    public String status { get; set; }

    /**
     * @description The description of the action
     * @type String
     */
    @AuraEnabled
    public String description { get; set; }

    /**
     * @description The number of records that were affected
     * @type String
     */
    @AuraEnabled
    public String numberOfRecords { get; set; }
}