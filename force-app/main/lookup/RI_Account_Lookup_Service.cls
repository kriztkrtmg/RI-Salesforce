/**
 * @description RI_Account_Lookup_Service
 * @author Sushant Babu Luitel
 * @date 2025-08-22
 */
public with sharing class RI_Account_Lookup_Service {
    /**
     * @description lookup details for the account
     * @param accountId
     * @return boolean
     */
    @AuraEnabled(cacheable=false)
    public static boolean lookupDetailsForAccount(String accountId) {
        if (String.isBlank(accountId) || !Schema.sObjectType.Account.isAccessible()) {
            return false;
        }

        // Property and auto are independent products on Lookup Digital. A failure
        // on one (e.g. Fenris property entitlement issue → 403) must not block
        // the other from persisting. Wrap each callout in its own try so the
        // working side still lands on the account even if the other side errors.
        RI_Lookup_Property_Response_DTO propertyResponse = null;
        RI_Lookup_Auto_Prefill_Response_DTO autoResponse = null;

        try {
            propertyResponse = getPropertyResponseIfNeeded(accountId);
        } catch (Exception e) {
            Logger.error('Property lookup failed (continuing with auto): ' + e.getMessage());
        }

        try {
            autoResponse = getAutoResponseIfNeeded(accountId);
        } catch (Exception e) {
            Logger.error('Auto lookup failed (continuing with property): ' + e.getMessage());
        }

        try {
            return processLookupResponses(propertyResponse, autoResponse, accountId);
        } catch (Exception e) {
            Logger.error('Error persisting lookup results: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Get property response if property lookup is needed
     * @param accountId
     * @return RI_Lookup_Property_Response_DTO
     */
    private static RI_Lookup_Property_Response_DTO getPropertyResponseIfNeeded(String accountId) {
        return RI_Lookup_Service_Helper.checkIfPropertyLookedUp(accountId)
            ? null
            : proceedWithPropertyLookup(accountId);
    }

    /**
     * @description Get auto response if auto lookup is needed
     * @param accountId
     * @return RI_Lookup_Auto_Prefill_Response_DTO
     */
    private static RI_Lookup_Auto_Prefill_Response_DTO getAutoResponseIfNeeded(String accountId) {
        return RI_Lookup_Service_Helper.checkIfAutoLookedUp(accountId) ? null : proceedWithAutoLookup(accountId);
    }

    /**
     * @description Process and persist lookup responses
     * @param propertyResponse
     * @param autoResponse
     * @param accountId
     * @return boolean
     */
    private static boolean processLookupResponses(
        RI_Lookup_Property_Response_DTO propertyResponse,
        RI_Lookup_Auto_Prefill_Response_DTO autoResponse,
        String accountId
    ) {
        boolean hasPropertyData = persistPropertyData(propertyResponse, accountId);
        boolean hasAutoData = persistAutoData(autoResponse, accountId);

        updateAccountLookupSource(accountId);

        return hasPropertyData || hasAutoData;
    }

    /**
     * @description Persist property data if response exists
     * @param propertyResponse
     * @param accountId
     * @return boolean
     */
    private static boolean persistPropertyData(RI_Lookup_Property_Response_DTO propertyResponse, String accountId) {
        if (propertyResponse == null || !checkIfPropertyDataValidToPersist(propertyResponse)) {
            return false;
        }
        Account account = [
            SELECT Id, ShippingStreet, ShippingPostalCode, ShippingStateCode
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        String street = safeGet(account.ShippingStreet);
        String postal = safeGet(account.ShippingPostalCode);
        String state = safeGet(account.ShippingStateCode);

        String propertyKey = (street + postal + state).replace(' ', '');

        RI_Lookup_Service.persistPropertyDetails(propertyResponse, accountId, propertyKey);
        return true;
    }

    /**
     * @description Persist auto data if response exists
     * @param autoResponse
     * @param accountId
     * @return boolean
     */
    private static boolean persistAutoData(RI_Lookup_Auto_Prefill_Response_DTO autoResponse, String accountId) {
        if (autoResponse == null || !checkIfAutoDataValidToPersist(autoResponse)) {
            return false;
        }

        RI_LookupPersistAutoData.persistAutoPrefillDetails(autoResponse, accountId);
        return true;
    }

    /**
     * @description check if auto data is valid to persist
     * @param autoResponse
     * @return boolean
     */
    private static boolean checkIfAutoDataValidToPersist(RI_Lookup_Auto_Prefill_Response_DTO autoResponse) {
        if (autoResponse == null) {
            return false;
        }

        if (autoResponse.vehicles == null || autoResponse.vehicles.size() == 0) {
            return false;
        }
        return true;
    }

    /**
     * @description check if property data is valid to persist
     * @param propertyResponse
     * @return boolean
     */
    private static boolean checkIfPropertyDataValidToPersist(RI_Lookup_Property_Response_DTO propertyResponse) {
        if (propertyResponse == null) {
            return false;
        }

        return hasValidPropertyFields(propertyResponse);
    }

    /**
     * @description check if property response has at least one valid field
     * @param propertyResponse
     * @return boolean
     */
    private static boolean hasValidPropertyFields(RI_Lookup_Property_Response_DTO propertyResponse) {
        List<Object> fieldsToCheck = new List<Object>{
            propertyResponse.totalArea,
            propertyResponse.lotSize,
            propertyResponse.yearBuilt,
            propertyResponse.ownerName,
            propertyResponse.dwellUse,
            propertyResponse.garageType
        };

        for (Object field : fieldsToCheck) {
            if (field != null) {
                return true;
            }
        }
        return false;
    }

    /**
     * @description check if the account has been looked up
     * @param accountId
     * @return boolean
     */
    @AuraEnabled(cacheable=false)
    public static boolean checkIfAccountLookedUp(String accountId) {
        if (String.isBlank(accountId) || !Schema.sObjectType.Account.isAccessible()) {
            return true;
        }

        Account account = [
            SELECT Id, Lookup_Source__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        if (String.isNotBlank(account.Lookup_Source__c)) {
            return true;
        }

        return RI_Lookup_Service_Helper.checkIfPropertyLookedUp(accountId) &&
            RI_Lookup_Service_Helper.checkIfAutoLookedUp(accountId);
    }

    /**
     * @description proceed with auto lookup
     * @param accountId
     * @return RI_Lookup_Auto_Prefill_Response_DTO
     */
    private static RI_Lookup_Auto_Prefill_Response_DTO proceedWithAutoLookup(String accountId) {
        if (String.isBlank(accountId)) {
            return null;
        }

        Account account = [
            SELECT
                Id,
                ShippingStreet,
                ShippingPostalCode,
                ShippingStateCode,
                ShippingCity,
                VRNA__First_Name__c,
                VRNA__Last_Name__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        String street = safeGet(account.ShippingStreet);
        String postal = safeGet(account.ShippingPostalCode);
        String state = safeGet(account.ShippingStateCode);
        String city = safeGet(account.ShippingCity);
        String firstName = safeGet(account.VRNA__First_Name__c);
        String lastName = safeGet(account.VRNA__Last_Name__c);

        RI_Lookup_Auto_Prefill_Request_DTO request = new RI_Lookup_Auto_Prefill_Request_DTO();
        RI_Lookup_Auto_Prefill_Request_DTO.Address address = new RI_Lookup_Auto_Prefill_Request_DTO.Address();
        address.addressLine1 = street;
        address.city = city;
        address.state = state;
        address.zipCode = postal;

        RI_Lookup_Auto_Prefill_Request_DTO.Person person = new RI_Lookup_Auto_Prefill_Request_DTO.Person();
        person.firstName = firstName;
        person.lastName = lastName;

        request.person = person;
        request.address = address;

        request.validate();

        RI_Lookup_Auto_Prefill_Response_DTO response = RI_Lookup_APICallService.getAutoPrefill(request);
        return response;
    }

    /**
     * @description proceed with property lookup
     * @param accountId
     * @return RI_Lookup_Property_Response_DTO
     */
    private static RI_Lookup_Property_Response_DTO proceedWithPropertyLookup(String accountId) {
        if (String.isBlank(accountId)) {
            return null;
        }

        Account account = [
            SELECT
                Id,
                ShippingStreet,
                ShippingPostalCode,
                ShippingStateCode,
                ShippingCity,
                VRNA__First_Name__c,
                VRNA__Last_Name__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        String street = safeGet(account.ShippingStreet);
        String postal = safeGet(account.ShippingPostalCode);
        String state = safeGet(account.ShippingStateCode);
        String city = safeGet(account.ShippingCity);

        RI_Lookup_Property_Request_DTO request = new RI_Lookup_Property_Request_DTO();
        request.addressLine1 = street;
        request.city = city;
        request.state = state;
        request.zipCode = postal;

        request.validate();

        RI_Lookup_Property_Response_DTO response = RI_Lookup_APICallService.getPropertyDetails(request);
        return response;
    }

    /**
     * @description safe get
     * @param value
     * @return String
     */
    private static String safeGet(String value) {
        return String.isNotBlank(value) ? value : '';
    }

    /**
     * @description update account lookup source
     * @param accountId
     */
    private static void updateAccountLookupSource(String accountId) {
        if (
            String.isBlank(accountId) ||
            !Schema.sObjectType.Account.isAccessible() ||
            !Schema.sObjectType.Account.isUpdateable()
        ) {
            return;
        }

        Account account = [
            SELECT Id, Lookup_Source__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        account.Lookup_Source__c = 'FENRIS';
        update account;
    }
}
