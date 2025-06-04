/**
 * @description DTO for the request object.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
public class RI_RNQ_RequestObjectDto {
	/**
	 * @description The carrier name.
	 */
	@AuraEnabled
	public String carrierName { get; set; }
	/**
	 * @description The reason for needing this carrier.
	 */
	@AuraEnabled
	public String whyDoYouNeedThisCarrier { get; set; }
	/**
	 * @description The type of target client.
	 */
    @AuraEnabled
	public String typeOfTargetClient { get; set; }
	/**
	 * @description Whether targeting any specific area.
	 */
    @AuraEnabled
	public String targetingAnySpecificArea { get; set; }
	/**
	 * @description The state applied for.
	 */
	@AuraEnabled
	public String stateAppliedFor { get; set; }
	/**
	 * @description The policy type.
	 */
	@AuraEnabled
	public String policyType { get; set; }
}