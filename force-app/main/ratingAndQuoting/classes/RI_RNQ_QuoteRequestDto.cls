/**
 * @description DTO for the quote request.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
public class RI_RNQ_QuoteRequestDto {
	/**
	 * @description The list of carrier codes.
	 */
	@AuraEnabled
	public List<String> carrierCodes { get; set; }
	/**
	 * @description The department.
	 */
	@AuraEnabled
	public String department { get; set; }
	/**
	 * @description The line of business type.
	 */
	@AuraEnabled
	public String lobType { get; set; }
	/**
	 * @description The policy ID.
	 */
	@AuraEnabled
	public String policyId { get; set; }
	/**
	 * @description The policy type.
	 */
	@AuraEnabled
	public String policyType { get; set; }
	/**
	 * @description Whether to use a quick quote.
	 */
    @AuraEnabled
	public Boolean quickQuote { get; set; }
	/**
	 * @description The quoting state.
	 */
    @AuraEnabled
	public String quotingState { get; set; }
	/**
	 * @description The source.
	 */
    @AuraEnabled
	public String source { get; set; }
	/**
	 * @description The status.
	 */
    @AuraEnabled
	public String status { get; set; }
}