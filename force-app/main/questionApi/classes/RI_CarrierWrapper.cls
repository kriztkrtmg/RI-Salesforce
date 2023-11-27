@SuppressWarnings( 'PMD.EmptyStatementBlock' )
@isTest
public class RI_CarrierWrapper {
    @AuraEnabled public String carrierName {get;set;}
    @AuraEnabled public String carrierCode {get;set;}
    @AuraEnabled public String carrierLogoUrl {get;set;}
    @AuraEnabled public String carrierWebsite {get;set;}
    @AuraEnabled public String carrierLogo {get;set;}
    @AuraEnabled public String integrationType {get;set;}
}