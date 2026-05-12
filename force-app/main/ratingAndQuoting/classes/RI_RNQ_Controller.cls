/**
 * Controller class for Rating and Quoting functionality
 *
 * @description This class provides methods to:
 * - Get carrier information and availability
 * - Check user permissions and appointments
 * - Retrieve policy market share data
 * - Handle carrier appointment requests
 */

@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_RNQ_Controller {
    /**
     * @description Gets the line of business from the policy type
     * @param policyType The type of policy (e.g. Auto, Home)
     * @return String The line of business
     */
    @AuraEnabled(cacheable=true)
    public static String getLobFromPolicyType(String policyType) {
        return RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get(policyType);
    }

    /**
     * @description Gets the number of available carriers for a given policy type, state and department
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
            List<String> carrierCodes = RI_RNQUtils.extractCarrierCodes(carriers);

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
     * @description Gets carrier attributes for the given carrier codes and filters
     * @param carrierCodes List of carrier codes to filter by
     * @param stateCode State code to filter carriers by
     * @param policyType Type of policy (e.g. Auto, Home)
     * @param policyDepartment Department the policy belongs to (e.g. Personal, Commercial)
     * @return List of Carrier_Attribute__c records matching the filter criteria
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
     * @description Gets the set of available carrier codes from a list of Carrier Attribute records
     * @param attributes List of Carrier_Attribute__c records to extract codes from
     * @return Set of carrier codes (Quoting_Carrier_Code__c) from the attribute records
     */
    private static Set<String> getAvailableCarrierCodes(List<Carrier_Attribute__c> attributes) {
        Set<String> codes = new Set<String>();
        for (Carrier_Attribute__c attr : attributes) {
            codes.add(attr.Quoting_Carrier_Code__c);
        }
        return codes;
    }

    /**
     * @description Filters carriers based on available carrier codes
     * @param carriers List of all RI_CarrierWrapper objects
     * @param availableCodes Set of carrier codes that are available for selection
     * @return List<RI_CarrierWrapper> Filtered list containing only available carriers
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
     * @description Method to retrieve list of carriers from external source (md_line_of_business)
     * @param lobType The line of business type (e.g. HOME, AUTO, FLOOD)
     * @param stateCode The state code (e.g. FL, GA, TX)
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

    /**
     * @description Method that returns Carrier_Attribute__c records based on filterSet
     * @param filterSet RI_RNQ_CarrierAttributeDto containing filter criteria
     * @return List<Carrier_Attribute__c> List of carrier attributes matching the filter criteria
     */
    @AuraEnabled
    public static List<Carrier_Attribute__c> getCarrierAttribute(RI_RNQ_CarrierAttributeDto filterSet) {
        // Generic base query
        String baseQuery = RI_RNQ_QueryHelper.getCarrierAttributeBaseQuery();

        // Adds up filters to basequery and returns Carrier_Attribute__c records
        return RI_RNQ_QueryHelper.fetchCarrierAttributes(filterSet, baseQuery);
    }

    /**
     * @description Update the policy with effective date.
     * Reason behind not checking if effective date is same or not is we don't want
     * additional query and check operations.
     * @param policyId The Id of the policy to update
     * @param effectiveDate The new effective date to set on the policy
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
     * @description Method to create Quote_Request__c record
     * @param requestData Base fields to create record (RI_RNQ_QuoteRequestDto)
     * @param accountId Account record Id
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
            Logger.error('Failed to create Quote_Request__c: ' + dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException('Failed to create quote request. Please try again later.');
        }
    }

    /**
     * @description Method to update Quote_Request__c record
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
            Logger.error('Failed to update Quote_Request__c: ' + dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException('Failed to update quote request. Please try again later.');
        }
    }

    /**
     * @description Checks if the current user has the RNG_Back_Office_Permission permission set
     * @return Boolean True if the user has the back office permission, false otherwise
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

    /**
     * @description Gets the policy market share for the given carrier account ids, policy type and quoting state
     * @param carrierAccountIds List of carrier account ids
     * @param policyType The type of policy (e.g. Auto, Home)
     * @param quotingState The state code to check carriers for
     * @return List of Policy_Market_Share__c records
     */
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
     * @description Method to get carrier appointment statuses
     * @param carrierAccountIds - List of carrier account ids
     * @param quotingState - Risk state
     * @return List of RI_RNQ_AppointmentRequestDto (holds logic to request appointment or not)
     */
    @AuraEnabled
    public static List<RI_RNQ_AppointmentRequestDto> getCarrierAppointmentRequests(
        List<String> carrierAccountIds,
        String quotingState
    ) {
        return RI_RNQCarrierAppointment.getCarrierAppointmentRequests(carrierAccountIds, quotingState);
    }

    /**
     * @description Method to create appointment request record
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
        } catch (Exception e) {
            // Surface the real cause — the original generic message hid lookup-filter
            // violations, missing Agent__c lookups, and picklist mismatches that the
            // user needs to act on. Logger captures full stack for audit; the
            // AuraHandledException message is what the LWC displays.
            String details = e instanceof DmlException
                ? ((DmlException) e).getDmlMessage(0)
                : e.getMessage();
            Logger.error('Failed to create appointment request: ' + details, e);
            Logger.saveLog();
            AuraHandledException ahe = new AuraHandledException('Failed to create appointment request: ' + details);
            ahe.setMessage('Failed to create appointment request: ' + details);
            throw ahe;
        }
    }
}
