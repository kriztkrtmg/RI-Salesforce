@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_RNQ_Controller {
    @AuraEnabled(cacheable=true)
    public static String getLobFromPolicyType(String policyType) {
        return RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(policyType);
    }

    /**
     * Gets the number of available carriers for a given policy type, state and department
     * @param policyType The type of policy (e.g. Auto, Home)
     * @param quotingState The state code to check carriers for
     * @param policyDepartment The department code
     * @return String The number of available carriers as a string
     * @throws AuraHandledException if there is an error getting carrier data
     */
    @AuraEnabled(cacheable=true)
    public static String getNumberOfCarriersAvailable(String policyType, String quotingState, String policyDepartment) {
        try {
            // Get line of business and available carriers
            String lobType = getLobFromPolicyType(policyType);
            List<RI_CarrierWrapper> carriers = getCarriersForStateAndLOB(lobType, quotingState);

            // Extract carrier codes
            List<String> carrierCodes = extractCarrierCodes(carriers);

            // Get carrier attributes
            List<Carrier_Attribute__c> carrierAttributes = getCarrierAttributesForCodes(
                carrierCodes,
                quotingState,
                policyType,
                policyDepartment
            );

            // Get final filtered carriers
            List<RI_CarrierWrapper> availableCarriers = filterAvailableCarriers(
                carriers,
                getAvailableCarrierCodes(carrierAttributes)
            );

            Logger.info(
                'Found ' +
                    availableCarriers.size() +
                    ' available carriers for policy type: ' +
                    policyType +
                    ' in state: ' +
                    quotingState
            );

            return String.valueOf(availableCarriers.size());
        } catch (Exception e) {
            Logger.error('Error getting number of available carriers', e);
            throw new AuraHandledException('Error getting available carriers: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * Gets carrier attributes for the given parameters
     */
    private static List<Carrier_Attribute__c> getCarrierAttributesForCodes(
        List<String> carrierCodes,
        String stateCode,
        String policyType,
        String policyDepartment
    ) {
        RI_RNQ_CarrierAttributeDto dto = new RI_RNQ_CarrierAttributeDto();
        dto.stateCode = stateCode;
        dto.policyType = policyType;
        dto.policyDepartment = policyDepartment;
        dto.carrierCodes = carrierCodes;
        dto.raterAvailable = true;
        return getCarrierAttribute(dto);
    }

    /**
     * Extracts carrier codes from carrier wrapper objects
     */
    private static List<String> extractCarrierCodes(List<RI_CarrierWrapper> carriers) {
        List<String> carrierCodes = new List<String>();
        for (RI_CarrierWrapper carrier : carriers) {
            carrierCodes.add(carrier.carrierCode);
        }
        return carrierCodes;
    }

    /**
     * Gets set of available carrier codes from attributes
     */
    private static Set<String> getAvailableCarrierCodes(List<Carrier_Attribute__c> attributes) {
        Set<String> codes = new Set<String>();
        for (Carrier_Attribute__c attr : attributes) {
            codes.add(attr.Quoting_Carrier_Code__c);
        }
        return codes;
    }

    /**
     * Filters carriers based on available carrier codes
     */
    private static List<RI_CarrierWrapper> filterAvailableCarriers(
        List<RI_CarrierWrapper> carriers,
        Set<String> availableCodes
    ) {
        List<RI_CarrierWrapper> filtered = new List<RI_CarrierWrapper>();
        for (RI_CarrierWrapper carrier : carriers) {
            if (availableCodes.contains(carrier.carrierCode)) {
                filtered.add(carrier);
            }
        }
        return filtered;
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
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new AuraHandledException('Insufficient permissions to update Policy');
        }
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
        if (!Schema.sObjectType.Quote_Request__c.isCreateable()) {
            throw new AuraHandledException('Insufficient permissions to create Quote Request');
        }
        try {
            Quote_Request__c quoteRequest = RI_RNQ_Service.quoteRequestRecordBuilder(requestData, accountId);
            insert quoteRequest;
            return quoteRequest.Id;
        } catch (DMLException dmle) {
            throw new AuraHandledException('Failed to create quote request. Please try again later.');
        }
    }

    /**
     * Method to update Quote_Request__c record
     * @param requestData Base fields to create record (RI_RNQ_QuoteRequestDto)
     * @param accountId Account record Id
     * @param quoteRequestId Id of existing Quote_Request__c record to update
     * @return Id of updated Quote_Request__c record
     * @throws AuraHandledException if update fails
     */

    @AuraEnabled
    public static Id updateQuoteRequestRecord(
        RI_RNQ_QuoteRequestDto requestData,
        string accountId,
        String quoteRequestId
    ) {
        if (!Schema.sObjectType.Quote_Request__c.isUpdateable()) {
            throw new AuraHandledException('Insufficient permissions to update Quote Request');
        }
        try {
            Quote_Request__c quoteRequest = RI_RNQ_Service.quoteRequestRecordBuilder(requestData, accountId);
            quoteRequest.Id = quoteRequestId;
            update quoteRequest;
            return quoteRequest.Id;
        } catch (DMLException dmle) {
            throw new AuraHandledException('Failed to update quote request. Please try again later.');
        }
    }

    /**
     * Returns true if the current user has the RNG_Back_Office_Permission permission set
     */
    @AuraEnabled(cacheable=true)
    public static Boolean hasBackOfficePermission() {
        Id permissionSetId = RI_RNQ_QueryHelper.getPermissionSetId('RNG_Back_Office_Permission');
        if (permissionSetId == null) {
            return false;
        }
        List<PermissionSetAssignment> permissionSetAssignment = RI_RNQ_QueryHelper.getPermissionSetAssignment(
            UserInfo.getUserId(),
            permissionSetId
        );
        return !permissionSetAssignment.isEmpty();
    }

    @AuraEnabled
    public static List<Policy_Market_Share__c> getPolicyMarketShare(
        List<String> carrierAccountIds,
        String policyType,
        String quotingState
    ) {
        List<Policy_Market_Share__c> policyMarketShare = RI_RNQ_QueryHelper.getPolicyMarketShare(
            carrierAccountIds,
            policyType,
            quotingState
        );
        return policyMarketShare;
    }

    /**
     * Method to get carrier appointment statuses
     * @param carrierAccountIds - List of carrier account ids
     * @param policyType - Policy type
     * @param quotingState - Risk state
     * @return List of RI_RNQ_AppointmentRequestDto (holds logic to request appointment or not)
     */
    @AuraEnabled
    public static List<RI_RNQ_AppointmentRequestDto> getCarrierAppointmentRequests(
        List<String> carrierAccountIds,
        String policyType,
        String quotingState
    ) {
        // Get the Employee Account Id for the logged-in user
        Id employeeAccountId = RI_RNQ_QueryHelper.getEmployeeAccountIdOfUser(UserInfo.getUserId());

        if (employeeAccountId == null) {
            return new List<RI_RNQ_AppointmentRequestDto>();
        }

        Map<String, String> carrierStatusMap = new Map<String, String>();
        Map<String, Boolean> carrierSetRequestMap = new Map<String, Boolean>();

        // Set default values for all carriers upfront
        for (String carrierId : carrierAccountIds) {
            carrierStatusMap.put(carrierId, 'Request Now');
            carrierSetRequestMap.put(carrierId, true);
        }

        List<Request__c> requests = RI_RNQ_QueryHelper.getAppointmentRequests(
            carrierAccountIds,
            policyType,
            quotingState,
            employeeAccountId
        );

        // Loop through requests to determine status
        for (Request__c req : requests) {
            String carrierId = req.Carrier_Name__c;

            // If carrier already has 'Appointed' status, skip further processing for this carrier
            if (carrierStatusMap.get(carrierId) == 'Appointed') {
                carrierSetRequestMap.put(carrierId, false);
                continue;
            }

            String mappedStatus = RI_RNQ_Config.APPOINTMENT_STATUS_MAPPING.get(req.Carrier_Appointment_Status__c);
            if (mappedStatus == 'Appointed') {
                carrierStatusMap.put(carrierId, 'Appointed');
                carrierSetRequestMap.put(carrierId, false);
            } else if (mappedStatus == 'In Progress' && carrierStatusMap.get(carrierId) != 'Appointed') {
                carrierStatusMap.put(carrierId, 'In Progress');
                carrierSetRequestMap.put(carrierId, false);
            }
        }

        // Create DTOs from the processed data
        List<RI_RNQ_AppointmentRequestDto> result = new List<RI_RNQ_AppointmentRequestDto>();
        for (String carrierId : carrierAccountIds) {
            RI_RNQ_AppointmentRequestDto dto = new RI_RNQ_AppointmentRequestDto();
            dto.carrierAccountId = carrierId;
            dto.appointmentStatus = carrierStatusMap.get(carrierId);
            dto.setRequest = carrierSetRequestMap.get(carrierId);
            result.add(dto);
        }

        return result;
    }

    /**
     * Method to create appointment request record
     * @param requestData - Request data (RI_RNQ_RequestObjectDto)
     * @return Id of created appointment request record (Request__c)
     */
    @AuraEnabled
    public static Id createAppointmentRequestRecord(RI_RNQ_RequestObjectDto requestData) {
        if (!Schema.sObjectType.Request__c.isCreateable()) {
            throw new AuraHandledException('Insufficient permissions to create Appointment Request');
        }
        try {
            Request__c appointmentRequest = RI_RNQ_Service.appointmentRequestRecordBuilder(requestData);
            insert appointmentRequest;
            return appointmentRequest.Id;
        } catch (DMLException dmle) {
            throw new AuraHandledException('Failed to create appointment request. Please try again later.');
        }
    }
}
