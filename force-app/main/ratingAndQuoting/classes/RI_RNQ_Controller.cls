public without sharing class RI_RNQ_Controller {
	public static final String ERROR_MESSAGE = 'An error has occured. Please contact the Renegade SalesforceTeam. Please include this Log#: ';
	@AuraEnabled(cacheable=true)
	public static String getLobFromPolicyType(String policyType) {
		return RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(policyType);
	}

	@AuraEnabled
	public static List<RI_CarrierWrapper> getCarriersForStateAndLOB(String lobType, String stateCode) {
		List<RI_LOBCarrier> lobCarriers = RI_RNQ_LOBCarrierService.getLOBCarriers(lobType, stateCode);
		List<RI_CarrierWrapper> allCarriers = RI_LOBCarrier.convertToCarrierWrapper(lobCarriers);

		List<RI_CarrierWrapper> filteredCarriers = new List<RI_CarrierWrapper>();
		for (RI_CarrierWrapper carrier : allCarriers) {
			if (RI_RNQ_Config.INTEGRATION_TYPES.contains(carrier.integrationType)) {
				filteredCarriers.add(carrier);
			}
		}

		return filteredCarriers;
	}

	@AuraEnabled
	public static List<Carrier_Attribute__c> getCarrierAttribute(RI_RNQ_CarrierAttributeDto filterSet) {
		String baseQuery = RI_RNQ_QueryHelper.getCarrierAttributeBaseQuery();
		return RI_RNQ_QueryHelper.fetchCarrierAttributes(filterSet, baseQuery);
	}

	@AuraEnabled
	public static void savePolicyEffectiveDate(Id policyId, Date effectiveDate) {
		VRNA__Policy__c updatePolicy = new VRNA__Policy__c(Id = policyId, VRNA__Effective_Date__c = effectiveDate);
		try {
			update updatePolicy;
		} catch (Exception e) {
			Logger.error(e.getMessage(), e);
			Logger.saveLog();
			throw new AuraHandledException(e.getMessage());
		}
	}

	@AuraEnabled
	public static Id createQuoteRequestRecord(RI_RNQ_QuoteRequestDto requestData) {
		Quote_Request__c quoteRequest = new Quote_Request__c();
		quoteRequest.Policy__c = requestData.policyId;
		quoteRequest.Policy_Type__c = requestData.policyType;
		quoteRequest.Line_of_Business_Type__c = requestData.lobType;
		quoteRequest.Department__c = requestData.department;
		quoteRequest.Quoting_State__c = requestData.quotingState;
		quoteRequest.Quick_Quote__c = requestData.quickQuote;
		quoteRequest.Source__c = requestData.source;
		quoteRequest.Status__c = requestData.status;
		quoteRequest.Carrier_Codes__c = String.join(requestData.carrierCodes, ',');
		quoteRequest.Last_Stage__c =
			'Q&A: ' + RI_RNQ_QueryHelper.getFirstHeaderLabel(quoteRequest.Line_of_Business_Type__c);
		if(requestData.lobType == 'HOME'){
			quoteRequest.Property__c = RI_RNQ_QueryHelper.getPropertyAssetFromPolicy(requestData.policyId);
		}
		try {
			insert quoteRequest;
		} catch (DMLException dmle) {
			Logger.error(dmle.getMessage(), dmle);
			Logger.saveLog();
			throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
		}
		return quoteRequest.Id;
	}
}
