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
		List<Account> employeeAccounts = [
			SELECT Id
			FROM Account
			WHERE
				VRNA__Producers_User_Record__c = :UserInfo.getUserId()
				AND RecordType.DeveloperName = 'Employee'
				AND VRNA__Active_Employee__c = TRUE
			LIMIT 1
		];

		if (employeeAccounts.isEmpty()) {
			return new List<RI_RNQ_AppointmentRequestDto>();
		}

		Id employeeAccountId = employeeAccounts[0].Id;

		// Query Request__c records with the specified criteria
		List<Request__c> requests = [
			SELECT
				Id,
				Request_Type__c,
				Request_Subtype__c,
				Agent_Name__c,
				State_Applied_For__c,
				Target_LOB__c,
				Carrier_Name__c,
				Carrier_Appointment_Status__c,
				Agent__c
			FROM Request__c
			WHERE
				Request_Type__c = 'Carrier Appointment'
				AND Request_Subtype__c = 'Appointment'
				AND State_Applied_For__c INCLUDES (:quotingState)
				AND Target_LOB__c INCLUDES (:policyType)
				AND Carrier_Name__c IN :carrierAccountIds
				AND Agent__c = :employeeAccountId
			ORDER BY CreatedDate DESC
		];

		// Initialize result list
		List<RI_RNQ_AppointmentRequestDto> result = new List<RI_RNQ_AppointmentRequestDto>();

		// Group requests by Carrier_Name__c
		Map<String, List<Request__c>> requestsByCarrier = new Map<String, List<Request__c>>();
		for (Request__c req : requests) {
			if (!requestsByCarrier.containsKey(req.Carrier_Name__c)) {
				requestsByCarrier.put(req.Carrier_Name__c, new List<Request__c>());
			}
			requestsByCarrier.get(req.Carrier_Name__c).add(req);
		}

		// Calculate status for each carrier
		for (String carrierId : carrierAccountIds) {
			RI_RNQ_AppointmentRequestDto dto = new RI_RNQ_AppointmentRequestDto();
			dto.carrierAccountId = carrierId;
			dto.appointmentStatus = 'Request Appointment';
			dto.setAppointment = true;

			if (requestsByCarrier.containsKey(carrierId)) {
				List<Request__c> carrierRequests = requestsByCarrier.get(carrierId);
				Boolean hasAppointed = false;
				Boolean hasInProgress = false;

				for (Request__c req : carrierRequests) {
					String mappedStatus = RI_RNQ_Config.APPOINTMENT_STATUS_MAPPING.get(
						req.Carrier_Appointment_Status__c
					);
					if (mappedStatus == 'Appointed') {
						hasAppointed = true;
						break; // If we find an Appointed status, we can stop checking
					} else if (mappedStatus == 'In Progress') {
						hasInProgress = true;
					}
				}

				// Set the final status based on the priority: Appointed > In Progress > Request Appointment
				if (hasAppointed) {
					dto.appointmentStatus = 'Appointed';
					dto.setAppointment = false;
				} else if (hasInProgress) {
					dto.appointmentStatus = 'In Progress';
					dto.setAppointment = false;
				}
			}

			result.add(dto);
		}

		return result;
	}
}
