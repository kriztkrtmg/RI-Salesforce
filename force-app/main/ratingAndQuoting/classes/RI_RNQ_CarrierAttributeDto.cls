/**
 * @description DTO for the carrier attributes.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
public class RI_RNQ_CarrierAttributeDto {
	/**
	 * @description The state code.
	 */
	@AuraEnabled
	public String stateCode { get; set; }
	/**
	 * @description The policy type.
	 */
	@AuraEnabled
	public String policyType { get; set; }
	/**
	 * @description The list of carrier codes.
	 */
	@AuraEnabled
	public List<String> carrierCodes { get; set; }
	/**
	 * @description The policy department.
	 */
	@AuraEnabled
	public String policyDepartment { get; set; }
	/**
	 * @description Whether the rater is available.
	 */
	@AuraEnabled
	public Boolean raterAvailable { get; set; }
}