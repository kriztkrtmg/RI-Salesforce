public class RI_ServiceRequestHelper {
  @AuraEnabled public String serviceRequestType { get; set; }
  @AuraEnabled public String subType { get; set; }
  @AuraEnabled public String priority { get; set; }
  @AuraEnabled public String details { get; set; }
  @AuraEnabled public Id policyId { get; set; }
}