@SuppressWarnings('PMD.EmptyStatementBlock')
@isTest
public class RI_RNQ_CarrierAttributeDto {
	@AuraEnabled
	public String stateCode { get; set; }
	@AuraEnabled
	public String policyType { get; set; }
	@AuraEnabled
	public List<String> carrierCodes { get; set; }
	@AuraEnabled
	public String policyDepartment { get; set; }
	@AuraEnabled
	public String raterAvailable { get; set; }
}
