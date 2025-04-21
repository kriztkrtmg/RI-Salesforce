public without sharing class RI_RNQ_Controller {

	public static final String ERROR_MESSAGE = 'An error has occured. Please contact the Renegade SalesforceTeam. Please include this Log#: ';
	
	@AuraEnabled(cacheable=true)
	public static String getLobFromPolicyType(String policyType) {
		return RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(policyType);
	}

	/**
	 * Method to retrieve list of carriers from external source (md_line_of_business)
	 * @param lobType = HOME/AUTO/FLOOD, stateCode = FL,GA...etc
	 * @return integration type filtered carriers from md_line_of_business.
	 */
	@AuraEnabled
	public static List<RI_CarrierWrapper> getCarriersForStateAndLOB(String lobType, String stateCode) {

		List<RI_LOBCarrier> lobCarriers = RI_RNQ_Service.getLOBCarriers(lobType, stateCode);
		List<RI_CarrierWrapper> allCarriers = RI_LOBCarrier.convertToCarrierWrapper(lobCarriers);

		List<RI_CarrierWrapper> filteredCarriers = new List<RI_CarrierWrapper>();

		/**
		 * Since md_line_of_business returns documents having various integrationType.
		 * Then filters documents that falls on RI_RNQ_Config.INTEGRATION_TYPES.
		 */
		for (RI_CarrierWrapper carrier : allCarriers) {
			if (RI_RNQ_Config.INTEGRATION_TYPES.contains(carrier.integrationType)) {
				filteredCarriers.add(carrier);
			}
		}

		return filteredCarriers;
	}

	// Method that returns Carrier_Attribute__c records based on filterSet
	@AuraEnabled
	public static List<Carrier_Attribute__c> getCarrierAttribute(RI_RNQ_CarrierAttributeDto filterSet) {
		
		// Generic base query
		String baseQuery = RI_RNQ_QueryHelper.getCarrierAttributeBaseQuery();

		// Adds up filters to basequery and returns Carrier_Attribute__c records
		return RI_RNQ_QueryHelper.fetchCarrierAttributes(filterSet, baseQuery);
	}

	/**
	 * Update the policy with effective date.
	 * Reason behind not checking if effective date is same or not is we don't want
	 * additional query and check operations.
	 */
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

	/**
	 * Method to create Quote_Request__c record
	 * @param accountId(account record Id), requestData = base fields to create record (RI_RNQ_QuoteRequestDto)
	 * @return Id of created Quote_Request__c record
	 */
	@AuraEnabled
	public static Id createQuoteRequestRecord(RI_RNQ_QuoteRequestDto requestData, string accountId) {
		Quote_Request__c quoteRequest = RI_RNQ_Service.quoteRequestRecordBuilder(requestData, accountId);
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