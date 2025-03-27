public class RI_CarrierAttributeFilter {
  @AuraEnabled public String state { get; set; }
  @AuraEnabled public String lob { get; set; }
  @AuraEnabled public String subLob { get; set; }
  @AuraEnabled public List<String> discounts { get; set; }
  @AuraEnabled public String appointmentStatus { get; set; }
  @AuraEnabled public String additionalQualifier { get; set; }
  @AuraEnabled public List<String> appetites {get; set;}
  @AuraEnabled public String raterAvailable { get; set; }
  @AuraEnabled public String department { get; set; }
}