/**
 * @description       : Mark as lost DTO
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 06-03-2025
 * @last modified by  : Sankalpa KC
 **/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_MarkAsLostDto {
    /**
     * @description The ID of the policy to be marked as lost
     * @type String
     */
    @AuraEnabled
    public String policyId { get; set; }

    /**
     * @description The reason for marking the policy as lost (from picklist)
     * @type String
     */
    @AuraEnabled
    public String lostReason { get; set; }

    /**
     * @description The date to be used for the next X date field
     * @type String
     */
    @AuraEnabled
    public String nextXDate { get; set; }

    /**
     * @description The detailed reason for marking the policy as lost
     * @type String
     */
    @AuraEnabled
    public String detailedLostReason { get; set; }

    /**
     * @description The type of pipeline (policy or renewal)
     * @type String
     */
    @AuraEnabled
    public String pipelineType { get; set; }

    /**
     * @description The effort made to save the policy before marking as lost
     * @type String
     */
    @AuraEnabled
    public String saveEffort { get; set; }

    /**
     * @description Whether to create a new Winback prospective policy
     * @type Boolean
     */
    @AuraEnabled
    public Boolean winback { get; set; }
}
