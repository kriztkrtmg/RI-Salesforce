/**
 * @description       : Fetch carriers for agent view based on Carrier Attribute Object.
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 04-29-2025
 * @last modified by  : Sumee
**/
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public with sharing class FilteredCarrierLibraryController {

    @AuraEnabled(cacheable=true)
    public static List<Carrier_Attribute__c> getAvailableCarriers(String riskState, String policyType, String department) {
        String likeDepartment = '%' + department + '%';
        List<Carrier_Attribute__c> carrierAttributes = [
            SELECT
                Id,
                Carrier__c,
                Carrier__r.Name,
                Carrier__r.Commission_Percentage__c,
                Carrier__r.Carrier_Portal_URL__c,
                Additional_Qualifier_c__c,
                Appointed_LOBs__c,
                State__c,
                Rating__c,
                Accepting_Appointments__c
            FROM
                Carrier_Attribute__c
            WHERE
                Additional_Qualifier_c__c LIKE :likeDepartment AND
                Appointed_LOBs__c = :policyType
                AND State__c = :riskState
        ];

        if (!carrierAttributes.isEmpty()){
            return carrierAttributes;
        }
        return new List<Carrier_Attribute__c>();
    }

    public class CarrierAttributeWrapper {
        @AuraEnabled public String carrierName;
        @AuraEnabled public String nbAppetite;
        @AuraEnabled public String renegadeAppointed;
        @AuraEnabled public String carrierPortalLink;

        public CarrierAttributeWrapper(String carrierName, String nbAppetite, String renegadeAppointed, String portalURL) {
            this.carrierName = carrierName;
            this.nbAppetite = nbAppetite;
            this.renegadeAppointed = renegadeAppointed;
            this.carrierPortalLink = portalURL;
        }
    }
}