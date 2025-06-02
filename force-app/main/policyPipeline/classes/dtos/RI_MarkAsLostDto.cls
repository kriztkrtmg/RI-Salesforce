/**
 * @description       : Mark as lost DTO
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 06-02-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_MarkAsLostDto {
    @AuraEnabled
    public String policyId { get; set; }
    @AuraEnabled
    public String lostReason { get; set; }
    @AuraEnabled
    public String nextXDate { get; set; }
    @AuraEnabled
    public String detailedLostReason { get; set; }
}
