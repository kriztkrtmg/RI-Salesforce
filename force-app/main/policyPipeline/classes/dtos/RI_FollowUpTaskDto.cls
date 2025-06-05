/**
 * @description       : Follow up task DTO
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 06-03-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_FollowUpTaskDto {
    /**
     * @description List of Policy IDs for which follow-up tasks need to be created
     * @type List<String>
     */
    @AuraEnabled
    public List<String> policyIds { get; set; }

    /**
     * @description Date when the follow-up task should be completed
     * @type String
     * @format YYYY-MM-DD
     */
    @AuraEnabled
    public String followUpDate { get; set; }

    /**
     * @description Priority level of the follow-up task
     * @type String
     * @values High, Normal, Low
     */
    @AuraEnabled
    public String priority { get; set; }

    /**
     * @description Detailed description of the follow-up task -> Maps to Audit Trail field
     * @type String
     */
    @AuraEnabled
    public String description { get; set; }

    /**
     * @description The subject of the follow-up task e.g. Call, Email, etc.
     * @type String
     */
    @AuraEnabled
    public String subject { get; set; }

}
