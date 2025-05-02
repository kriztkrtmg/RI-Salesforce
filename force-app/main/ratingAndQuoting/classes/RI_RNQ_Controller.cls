public without sharing class RI_RNQ_Controller {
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
		try {
			VRNA__Policy__c updatePolicy = new VRNA__Policy__c(Id = policyId, VRNA__Effective_Date__c = effectiveDate);
			update updatePolicy;
		} catch (Exception e) {
			throw new AuraHandledException('Failed to update the policy effective date.');
		}
	}

	/**
	 * Method to create Quote_Request__c record
	 * @param accountId(account record Id), requestData = base fields to create record (RI_RNQ_QuoteRequestDto)
	 * @return Id of created Quote_Request__c record
	 */
	@AuraEnabled
	public static Id createQuoteRequestRecord(RI_RNQ_QuoteRequestDto requestData, string accountId) {
		try {
			Quote_Request__c quoteRequest = RI_RNQ_Service.quoteRequestRecordBuilder(requestData, accountId);
			insert quoteRequest;
			return quoteRequest.Id;
		} catch (DMLException dmle) {
			throw new AuraHandledException('Failed to create quote request. Please try again later.');
		}
	}

	/**
	 * Returns true if the current user has the RNG_Back_Office_Permission permission set
	 */
	@AuraEnabled(cacheable=true)
	public static Boolean hasBackOfficePermission() {
		Id psId;
		try {
			psId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Back_Office_Permission' LIMIT 1].Id;
		} catch (Exception e) {
			return false;
		}
		List<PermissionSetAssignment> psa = [
			SELECT Id
			FROM PermissionSetAssignment
			WHERE AssigneeId = :UserInfo.getUserId() AND PermissionSetId = :psId
			LIMIT 1
		];
		return !psa.isEmpty();
	}

	@AuraEnabled
	public static List<RI_RNQ_AppointmentRequestDto> getCarrierAppointmentRequests(
		List<String> carrierAccountIds,
		String policyType,
		String quotingState
	) {
		// Get the Employee Account Id for the logged-in user
		Id employeeAccountId = RI_RNQ_QueryHelper.getEmployeeAccountIdOfLoggedInUser();

		if (employeeAccountId == null) {
			return new List<RI_RNQ_AppointmentRequestDto>();
		}

		// Initialize result list and build a Map to hold statuses
		List<RI_RNQ_AppointmentRequestDto> result = new List<RI_RNQ_AppointmentRequestDto>();
		Map<String, String> carrierStatusMap = new Map<String, String>();
		Map<String, Boolean> carrierSetRequestMap = new Map<String, Boolean>();

		// Set default values for all carriers upfront
		for (String carrierId : carrierAccountIds) {
			carrierStatusMap.put(carrierId, 'Request Now');
			carrierSetRequestMap.put(carrierId, true);
		}

		// Process requests to find highest priority status for each carrier
		List<Request__c> requests = RI_RNQ_QueryHelper.getAppointmentRequests(
			carrierAccountIds,
			policyType,
			quotingState,
			employeeAccountId
		);

		// Single loop through requests to determine status
		for (Request__c req : requests) {
			String carrierId = req.Carrier_Name__c;
			String mappedStatus = RI_RNQ_Config.APPOINTMENT_STATUS_MAPPING.get(req.Carrier_Appointment_Status__c);

			// Appointed is highest priority - if found, set and skip remaining requests for this carrier
			if (mappedStatus == 'Appointed') {
				carrierStatusMap.put(carrierId, 'Appointed');
				carrierSetRequestMap.put(carrierId, false);
			}
			// In Progress is medium priority - set only if not already Appointed
			else if (mappedStatus == 'In Progress' && carrierStatusMap.get(carrierId) != 'Appointed') {
				carrierStatusMap.put(carrierId, 'In Progress');
				carrierSetRequestMap.put(carrierId, false);
			}
		}

		// Create DTOs from the processed data
		for (String carrierId : carrierAccountIds) {
			RI_RNQ_AppointmentRequestDto dto = new RI_RNQ_AppointmentRequestDto();
			dto.carrierAccountId = carrierId;
			dto.appointmentStatus = carrierStatusMap.get(carrierId);
			dto.setRequest = carrierSetRequestMap.get(carrierId);
			result.add(dto);
		}

		return result;
	}

	@AuraEnabled
	public static Id createAppointmentRequestRecord(RI_RNQ_RequestObjectDto requestData) {
		try {
			Request__c appointmentRequest = RI_RNQ_Service.appointmentRequestRecordBuilder(requestData);
			insert appointmentRequest;
			return appointmentRequest.Id;
		} catch (DMLException dmle) {
			throw new AuraHandledException('Failed to create appointment request. Please try again later.');
		}
	}
}
