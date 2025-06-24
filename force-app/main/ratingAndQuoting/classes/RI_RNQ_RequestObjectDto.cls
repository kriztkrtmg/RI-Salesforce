public class RI_RNQ_RequestObjectDto {
    @AuraEnabled
    public String carrierName { get; set; }
    @AuraEnabled
    public String whyDoYouNeedThisCarrier { get; set; }
    @AuraEnabled
    public String typeOfTargetClient { get; set; }
    @AuraEnabled
    public String targetingAnySpecificArea { get; set; }
    @AuraEnabled
    public String stateAppliedFor { get; set; }
    @AuraEnabled
    public String policyType { get; set; }
}
