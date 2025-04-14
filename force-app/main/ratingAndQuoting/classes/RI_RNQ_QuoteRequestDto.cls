@SuppressWarnings('PMD.EmptyStatementBlock')
@isTest
public class RI_RNQ_QuoteRequestDto {
	@AuraEnabled
	public List<String> carrierCodes { get; set; }
    @AuraEnabled
	public String department { get; set; }
	@AuraEnabled
	public String lobType { get; set; }
	@AuraEnabled
	public String policyId { get; set; }
	@AuraEnabled
	public String policyType { get; set; }
    @AuraEnabled
	public Boolean quickQuote { get; set; }
    @AuraEnabled
	public String quotingState { get; set; }
    @AuraEnabled
	public String source { get; set; }
    @AuraEnabled
	public String status { get; set; }
}
