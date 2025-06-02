/**
 * @description       : Follow up task DTO
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 06-02-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_FollowUpTaskDto {
    @AuraEnabled
    public List<String> policyIds { get; set; }
    @AuraEnabled
    public String followUpDate { get; set; }
    @AuraEnabled
    public String priority { get; set; }
    @AuraEnabled
    public String description { get; set; }
    @AuraEnabled
    public String subject { get; set; }

}
