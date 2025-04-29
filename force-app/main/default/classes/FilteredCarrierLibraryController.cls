/**
 * @description       : Fetch carriers for agent view based on Carrier Attribute Object.
 * @author            : Sumee
 * @group             :
 * @last modified on  : 04-29-2025
 * @last modified by  : Sumee
 **/
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public with sharing class FilteredCarrierLibraryController {
	@AuraEnabled
	public static List<CarrierAttributeWrapper> getAvailableCarriers(
		String riskState,
		String policyType,
		String department
	) {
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
			FROM Carrier_Attribute__c
			WHERE
				Additional_Qualifier_c__c LIKE :department
				AND Appointed_LOBs__c = :policyType
				AND State__c = :riskState
		];

		List<CarrierAttributeWrapper> results = new List<CarrierAttributeWrapper>();
		for (Carrier_Attribute__c ca : carrierAttributes) {
            CarrierAttributeWrapper carrierWrapper = new CarrierAttributeWrapper();
            carrierWrapper.carrierId = ca.Carrier__c;
            carrierWrapper.carrierName = ca.Carrier__r != null ? ca.Carrier__r.Name : null;
            carrierWrapper.commissionStatement = ca.Carrier__r != null ? ca.Carrier__r.Commission_Percentage__c : null;
            carrierWrapper.carrierUrl = ca.Carrier__r != null ? ca.Carrier__r.Carrier_Portal_URL__c : null;
            carrierWrapper.newBusiness = ca.Rating__c;
			results.add(carrierWrapper);
		}
		return results;
	}

	// DTO Wrapper class
	public class CarrierAttributeWrapper {
		@AuraEnabled
		public Id carrierId;
		@AuraEnabled
		public String carrierName;
		@AuraEnabled
		public String commissionStatement;
		@AuraEnabled
		public String carrierUrl;
		@AuraEnabled
		public String newBusiness;

        public CarrierAttributeWrapper() {
        }

		public CarrierAttributeWrapper(
			Id carrierId,
			String carrierName,
			String commissionStatement,
			String carrierUrl,
			String newBusiness
		) {
			this.carrierId = carrierId;
			this.carrierName = carrierName;
			this.commissionStatement = commissionStatement;
			this.carrierUrl = carrierUrl;
			this.newBusiness = newBusiness;
		}
	}
}
