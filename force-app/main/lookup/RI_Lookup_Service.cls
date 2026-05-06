/**
 * @description This class is used to lookup the details of a policy
 * It builds request, validates request, uses RI_Lookup_APICallService to call the API
 * and persist the details in the Salesforce object
 *
 * @author: Sushant Babu Luitel
 * @modified: 2025-05-22
 */
public with sharing class RI_Lookup_Service {
    /**
     * @description lookup details using the Fenris Lookup service. It is a entry point for the lookup service
     * @param policyId - policy id to lookup
     * @return boolean - true if lookup is successful, false otherwise
     */
    @AuraEnabled(cacheable=false)
    public static boolean lookupDetails(String policyId) {
        boolean lookupSuccess = false;
        try {
            // validate policy id and get policy object
            VRNA__Policy__c policy = getPolicy(policyId);

            if (policy == null) {
                return false;
            }

            String policyType = policy.VRNA__Policy_Type__c;

            Logger.info('Proceeding with Lookup');
            if (policyType == 'Personal Auto') {
                lookupSuccess = proceedWithAutoLookup(policy);
            } else if (policyType == 'Homeowners' || policyType == 'Flood') {
                lookupSuccess = proceedWithHomeLookup(policy);
            }

            if (lookupSuccess && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                policy.Lookup_Source__c = 'FENRIS';
                update policy;
            }

            return lookupSuccess;
        } catch (Exception e) {
            Logger.error('Fenris Lookup Service Error: ' + e.getMessage());
        }
        Logger.saveLog();
        return lookupSuccess;
    }

    /**
     * @description validate policy id and return policy object
     * @param policyId
     * @return VRNA__Policy__c
     */
    private static VRNA__Policy__c getPolicy(String policyId) {
        if (String.isBlank(policyId)) {
            Logger.error('Policy ID cannot be blank');
            return null;
        }

        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            Logger.error('Policy is not accessible');
            return null;
        }
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Account__r.VRNA__First_Name__c,
                VRNA__Account__r.VRNA__Last_Name__c,
                VRNA__Account__r.VRNA__Birthdate__c,
                VRNA__Account__r.ShippingStreet,
                VRNA__Account__r.ShippingPostalCode,
                VRNA__Account__r.ShippingStateCode,
                VRNA__Account__r.ShippingCity,
                VRNA__Policy_Type__c,
                Lookup_Source__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId AND VRNA__Account__c != NULL
        ];

        return policy;
    }

    /**
     * @description proceed with auto lookup on Personal Auto policy
     * @param policy
     * @return boolean
     */
    public static boolean proceedWithAutoLookup(VRNA__Policy__c policy) {
        if (policy == null) {
            Logger.error('No Policy Passed');
            return false;
        }

        String street = safeGet(policy.VRNA__Account__r.ShippingStreet);
        String postal = safeGet(policy.VRNA__Account__r.ShippingPostalCode);
        String state = safeGet(policy.VRNA__Account__r.ShippingStateCode);
        String city = safeGet(policy.VRNA__Account__r.ShippingCity);
        String firstName = safeGet(policy.VRNA__Account__r.VRNA__First_Name__c);
        String lastName = safeGet(policy.VRNA__Account__r.VRNA__Last_Name__c);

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
        RI_LookupPersistAutoData.persistAutoPrefillDetails(response, policy.VRNA__Account__c);
        return true;
    }

    /**
     * @description proceed with home lookup on Flood policy
     * @param policy
     * @return boolean
     */
    public static boolean proceedWithHomeLookup(VRNA__Policy__c policy) {
        if (policy == null) {
            Logger.error('No Policy Passed');
            return false;
        }

        String street = safeGet(policy.VRNA__Account__r.ShippingStreet);
        String postal = safeGet(policy.VRNA__Account__r.ShippingPostalCode);
        String state = safeGet(policy.VRNA__Account__r.ShippingStateCode);
        String city = safeGet(policy.VRNA__Account__r.ShippingCity);

        String propertyKey = (street + postal + state).replace(' ', '');

        RI_Lookup_Property_Request_DTO request = new RI_Lookup_Property_Request_DTO();
        request.addressLine1 = street;
        request.city = city;
        request.state = state;
        request.zipCode = postal;

        request.validate();

        RI_Lookup_Property_Response_DTO response = RI_Lookup_APICallService.getPropertyDetails(request);
        return persistPropertyDetails(response, policy.VRNA__Account__c, propertyKey);
    }

    /**
     * @description save the property details in object Property__c
     * @param response
     * @param accountId
     * @param propertyKey
     * @return boolean
     */
    public static boolean persistPropertyDetails(
        RI_Lookup_Property_Response_DTO response,
        String accountId,
        String propertyKey
    ) {
        Logger.debug('persistPropertyDetails: ' + response);

        // check for non null
        if (response == null) {
            Logger.error('Response cannot be null');
            return false;
        }

        Property__c property = createPropertyObject(response, accountId);
        RI_LookupPropertyHelper.populateFieldsForUniqueKey(property, accountId);
        if (Schema.sObjectType.Property__c.isCreateable() && Schema.sObjectType.Property__c.isUpdateable()) {
            RI_LookupPropertyHelper.createOrUpdateProperty(property, propertyKey);
            return true;
        } else {
            return false;
        }
    }

    /**
     * @description create property object with response and account id
     * @param response
     * @param accountId
     * @return Property__c
     */
    public static Property__c createPropertyObject(RI_Lookup_Property_Response_DTO response, String accountId) {
        Property__c property = new Property__c();
        property.Account__c = accountId;

        assignIfNotBlankToField(response.dwellUse, property, 'Dwell_Use__c');
        assignIfNotBlankToField(response.basementType, property, 'Basement_Type__c');

        assignIfNotBlankToField(response.airConditioningType, property, 'Air_Conditioning_Type__c');
        assignIfNotNullToField(response.totalArea, property, 'Total_Area__c');
        assignIfNotBlankToField(response.buildingCondition, property, 'Building_Condition__c');
        assignIfNotBlankToField(response.buildingQuality, property, 'Building_Quality__c');
        assignIfNotBlankToField(response.garageType, property, 'Garage_Type__c');
        assignIfNotNullToField(response.numberOfGarageSpaces, property, 'Number_of_Garage_Spaces__c');
        assignIfNotNullToField(response.lotSize, property, 'Lot_Size__c');
        assignIfNotNullToField(response.numberOfFullBaths, property, 'Number_of_Full_Baths__c');
        assignIfNotNullToField(response.numberOfHalfBaths, property, 'Number_of_Half_Baths__c');
        assignIfNotNullToField(response.numberOfBedrooms, property, 'Number_of_Bed_Rooms__c');
        assignIfNotNullToField(response.numberOfRooms, property, 'Number_of_Rooms__c');
        assignIfNotBlankToField(response.numberOfStories, property, 'Number_of_Stories__c');
        assignIfNotBlankToField(response.swimmingPoolType, property, 'Swimming_Pool_Type__c');

        assignIfNotNullToField(response.yearBuilt, property, 'Year_Built__c');

        assignIfNotBlankToField(response.roofShapeType, property, 'Roof_Shape_Type__c');
        assignIfNotBlankToField(response.roofMaterialType, property, 'Roof_Material_Type__c');

        assignIfNotBlankToField(response.primaryHeatSource, property, 'Primary_Heat_Source__c');
        assignIfNotBlankToField(response.heatingFuelType, property, 'Heating_Fuel_Type__c');

        assignIfNotBlankToField(response.constructionType, property, 'Exterior_Wall_Material_Type__c');

        assignIfNotNullToField(response.unitNumber, property, 'Unit_Number__c');
        assignIfNotBlankToField(response.dwellingOccupancy, property, 'Dwelling_Occupancy__c');
        assignIfNotNullToField(response.numberOfOtherStructures, property, 'Number_of_Other_Structures__c');

        assignIfNotBlankToField(response.exteriorWallMaterialType, property, 'Exterior_Wall_Material_Type__c');
        assignIfNotBlankToField(response.foundationType, property, 'Foundation_Type__c');

        assignIfNotBlankToField(response.constructionStyle, property, 'Construction_Style__c');
        if (String.isNotBlank(response.lastSaleDate)) {
            property.Purchase_Date__c = parseToSFDate(response.lastSaleDate);
        }

        assignPropertyValues(response, property);
        assignMortgageDetails(response, property);

        property.Lookup_Source__c = 'FENRIS';
        return property;
    }

    /**
     * @description assign property values
     * @param response
     * @param property
     */
    private static void assignPropertyValues(RI_Lookup_Property_Response_DTO response, Property__c property) {
        assignIfNotBlankToField(response.assessorParcelNumber, property, 'Assessor_Parcel_Number__c');
        assignIfNotNullToField(response.estimatedMinimumMarketValue, property, 'Estimated_Minimum_Market_Value__c');
        assignIfNotNullToField(response.estimatedMaximumMarketValue, property, 'Estimated_Maximum_Market_Value__c');
        assignIfNotNullToField(response.landValue, property, 'Land_Value__c');
        assignIfNotNullToField(response.improvementValue, property, 'Improvement_Value__c');
        assignIfNotNullToField(response.assessmentYear, property, 'Assessment_Year__c');
        assignIfNotNullToField(response.assessedValue, property, 'Assessed_Value__c');
        assignIfNotNullToField(response.assessedMarketValue, property, 'Assessed_Market_Value__c');
        assignIfNotNullToField(response.lastSalePrice, property, 'Purchase_Amount__c');
    }

    /**
     * @description assign mortgage details
     * @param response
     * @param property
     */
    private static void assignMortgageDetails(RI_Lookup_Property_Response_DTO response, Property__c property) {
        assignIfNotNullToField(response.mortgageLoanToValue, property, 'Mortgagee_Loan_To_Value__c');
        assignIfNotNullToField(response.mortgageBalance, property, 'Mortgagee_Balance__c');
        assignIfNotNullToField(response.mortgageTotalLienBalance, property, 'Mortgagee_Total_Lien_Balance__c');
        assignIfNotNullToField(response.mortgageLoanAmount, property, 'Mortgagee_Loan_Amount__c');
        assignIfNotBlankToField(response.mortgageFullName, property, 'Mortgagee_Full_Name__c');
        assignIfNotBlankToField(response.mortgageLoanType, property, 'Mortgagee_Loan_Type__c');
        assignIfNotBlankToField(response.mortgageTitleCompany, property, 'Mortgagee_Title_Company__c');
    }

    /**
     * @description parse to SF date
     * @param dateString
     * @return Date
     */
    private static Date parseToSFDate(String dateString) {
        if (String.isBlank(dateString)) {
            return null;
        }
        return Date.valueOf(dateString);
    }

    /**
     * @description assign if not blank to field
     * @param value
     * @param obj
     * @param fieldName
     */
    private static void assignIfNotBlankToField(String value, SObject obj, String fieldName) {
        if (String.isBlank(value)) {
            return;
        }

        try {
            obj.put(fieldName, value);
        } catch (Exception e) {
            Logger.error('Error assigning value "' + value + '" to field "' + fieldName + '": ' + e.getMessage());
        }
    }

    /**
     * @description assign if not null to field
     * @param value
     * @param obj
     * @param fieldName
     */
    private static void assignIfNotNullToField(Object value, SObject obj, String fieldName) {
        if (value != null) {
            obj.put(fieldName, value);
        }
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
     * @description Invocable method for Flow to lookup policy details
     * @param policyIds List of policy IDs to lookup
     */
    @InvocableMethod(label='Asset Lookup')
    public static void lookupPolicyDetailsFromFlow(List<String> policyIds) {
        if (policyIds != null && !policyIds.isEmpty()) {
            Boolean result = lookupDetails(policyIds[0]);
            Logger.info('Lookup Status from lookupPolicyDetailsFromFlow: ' + result);
            Logger.saveLog();
        }
    }

    // ── Risk-Address-based prefill (used by RatingMaster multi-confirm flow) ──
    //
    // The pre-existing lookupDetails(policyId) path reads the request address from
    // policy.VRNA__Account__r.ShippingStreet/... — i.e. the Account's mailing
    // address. For RatingMaster's multi-policy confirmation flow the user has
    // just edited a per-policy Risk Address, so that path would silently ignore
    // the edit. The methods below mirror that flow but source the request from
    // policy.Risk_Address__*__s and stamp Property_*__c directly on the saved
    // Property__c so its Unique_Key__c reflects the risk location, not mailing.

    /**
     * Async batch prefill kicked off from RatingMaster's multi-confirm modal.
     * For each policy:
     *   - AUTO          → vehicle/driver prefill via /api/v1/fenris/autoprefill
     *   - HOME / FLOOD  → property prefill via /api/v1/fenris/property
     * Same-(account, addressKey) Home+Flood pairs share a single property call.
     *
     * Two-phase execution: all HTTP callouts run first (Phase 1), then all DML
     * (Phase 2). Apex disallows callouts after DML in the same transaction, so
     * mixing them per-policy in a single loop fails with "uncommitted work
     * pending" once the first policy's persistence runs. Per-policy errors in
     * each phase are caught independently — one failure never blocks the rest.
     */
    @Future(callout=true)
    public static void lookupForPoliciesAsync(Set<Id> policyIds) {
        if (policyIds == null || policyIds.isEmpty()) {
            return;
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            Logger.error('lookupForPoliciesAsync: Policy not accessible');
            Logger.saveLog();
            return;
        }
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Account__r.VRNA__First_Name__c,
                VRNA__Account__r.VRNA__Last_Name__c,
                VRNA__Account__r.VRNA__Birthdate__c,
                VRNA__Policy_Type__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s,
                Lookup_Source__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds AND VRNA__Account__c != NULL
        ];

        // ── Phase 1: callouts only — collect responses keyed by policy. No DML. ──
        Set<String> propertyKeysDone = new Set<String>();
        List<AutoLookupResult> autoResults = new List<AutoLookupResult>();
        List<PropertyLookupResult> propertyResults = new List<PropertyLookupResult>();

        for (VRNA__Policy__c policy : policies) {
            try {
                String policyType = policy.VRNA__Policy_Type__c;
                if ('Personal Auto'.equalsIgnoreCase(policyType)) {
                    RI_Lookup_Auto_Prefill_Response_DTO resp = callAutoPrefillForPolicy(policy);
                    if (resp != null) {
                        AutoLookupResult r = new AutoLookupResult();
                        r.policy = policy;
                        r.response = resp;
                        autoResults.add(r);
                    }
                } else if ('Homeowners'.equalsIgnoreCase(policyType) || 'Flood'.equalsIgnoreCase(policyType)) {
                    String dedupKey = buildPropertyDedupKey(policy);
                    if (String.isNotBlank(dedupKey) && !propertyKeysDone.contains(dedupKey)) {
                        propertyKeysDone.add(dedupKey);
                        RI_Lookup_Property_Response_DTO resp = callPropertyPrefillForPolicy(policy);
                        if (resp != null) {
                            PropertyLookupResult r = new PropertyLookupResult();
                            r.policy = policy;
                            r.response = resp;
                            propertyResults.add(r);
                        }
                    }
                }
            } catch (Exception ex) {
                Logger.error('Risk-Address callout failed for policy ' + policy.Id + ': ' + ex.getMessage());
            }
        }

        // ── Phase 2: DML only — persist all responses now that callouts are done. ──
        List<VRNA__Policy__c> toStamp = new List<VRNA__Policy__c>();

        for (AutoLookupResult r : autoResults) {
            try {
                RI_LookupPersistAutoData.persistAutoPrefillDetails(r.response, r.policy.VRNA__Account__c);
                if (String.isBlank(r.policy.Lookup_Source__c)) {
                    toStamp.add(new VRNA__Policy__c(Id = r.policy.Id, Lookup_Source__c = 'FENRIS'));
                }
            } catch (Exception ex) {
                Logger.error('Auto persist failed for policy ' + r.policy.Id + ': ' + ex.getMessage());
            }
        }

        for (PropertyLookupResult r : propertyResults) {
            try {
                persistPropertyFromRiskAddress(r.policy, r.response);
                if (String.isBlank(r.policy.Lookup_Source__c)) {
                    toStamp.add(new VRNA__Policy__c(Id = r.policy.Id, Lookup_Source__c = 'FENRIS'));
                }
            } catch (Exception ex) {
                Logger.error('Property persist failed for policy ' + r.policy.Id + ': ' + ex.getMessage());
            }
        }

        if (!toStamp.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            try {
                update toStamp;
            } catch (Exception ex) {
                Logger.error('Failed to stamp Lookup_Source__c on policies: ' + ex.getMessage());
            }
        }
        Logger.saveLog();
    }

    private class AutoLookupResult {
        public VRNA__Policy__c policy;
        public RI_Lookup_Auto_Prefill_Response_DTO response;
    }

    private class PropertyLookupResult {
        public VRNA__Policy__c policy;
        public RI_Lookup_Property_Response_DTO response;
    }

    /**
     * Builds a dedup key for property prefill — paired Home + Flood at the same
     * Risk Address share one /property call. Returns null when required fields
     * are missing (caller skips the call).
     */
    private static String buildPropertyDedupKey(VRNA__Policy__c policy) {
        if (
            policy.VRNA__Account__c == null ||
            String.isBlank(policy.Risk_Address__Street__s) ||
            String.isBlank(policy.Risk_Address__StateCode__s) ||
            String.isBlank(policy.Risk_Address__PostalCode__s)
        ) {
            return null;
        }
        return policy.VRNA__Account__c +
            '|' + policy.Risk_Address__Street__s.trim().toLowerCase() +
            '|' + policy.Risk_Address__StateCode__s.trim().toUpperCase() +
            '|' + policy.Risk_Address__PostalCode__s.trim();
    }

    /**
     * AUTO prefill callout (Phase 1). Returns the response DTO or null. Pure
     * callout: no DML so it can be safely batched with other callouts before
     * any persistence runs.
     */
    private static RI_Lookup_Auto_Prefill_Response_DTO callAutoPrefillForPolicy(VRNA__Policy__c policy) {
        if (policy == null || policy.VRNA__Account__r == null) {
            return null;
        }
        String street = safeGet(policy.Risk_Address__Street__s);
        String city = safeGet(policy.Risk_Address__City__s);
        String state = safeGet(policy.Risk_Address__StateCode__s);
        String postal = safeGet(policy.Risk_Address__PostalCode__s);
        String firstName = safeGet(policy.VRNA__Account__r.VRNA__First_Name__c);
        String lastName = safeGet(policy.VRNA__Account__r.VRNA__Last_Name__c);

        if (
            String.isBlank(street) ||
            String.isBlank(state) ||
            String.isBlank(firstName) ||
            String.isBlank(lastName)
        ) {
            Logger.info('Auto Risk-Address callout skipped for policy ' + policy.Id + ': missing field(s).');
            return null;
        }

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
        return RI_Lookup_APICallService.getAutoPrefill(request);
    }

    /**
     * PROPERTY prefill callout (Phase 1). Returns the response DTO or null.
     * Pure callout: no DML so it can be safely batched with other callouts
     * before any persistence runs.
     */
    private static RI_Lookup_Property_Response_DTO callPropertyPrefillForPolicy(VRNA__Policy__c policy) {
        if (policy == null || policy.VRNA__Account__c == null) {
            return null;
        }
        String street = safeGet(policy.Risk_Address__Street__s);
        String city = safeGet(policy.Risk_Address__City__s);
        String state = safeGet(policy.Risk_Address__StateCode__s);
        String postal = safeGet(policy.Risk_Address__PostalCode__s);

        if (String.isBlank(street) || String.isBlank(state)) {
            Logger.info('Property Risk-Address callout skipped for policy ' + policy.Id + ': missing address field(s).');
            return null;
        }

        RI_Lookup_Property_Request_DTO request = new RI_Lookup_Property_Request_DTO();
        request.addressLine1 = street;
        request.city = city;
        request.state = state;
        request.zipCode = postal;
        request.validate();

        RI_Lookup_Property_Response_DTO response = RI_Lookup_APICallService.getPropertyDetails(request);
        if (response == null) {
            Logger.error('Property prefill returned null for policy ' + policy.Id);
        }
        return response;
    }

    /**
     * Persists a Property__c from a property prefill response, stamping
     * Property_Street/Postal/State directly from the Risk Address. Bypasses
     * RI_LookupPropertyHelper.populateFieldsForUniqueKey because that helper
     * sources address from Account.ShippingStreet, which is mailing address —
     * wrong here, where the user just confirmed a per-policy Risk Address.
     */
    private static void persistPropertyFromRiskAddress(
        VRNA__Policy__c policy,
        RI_Lookup_Property_Response_DTO response
    ) {
        if (policy == null || policy.VRNA__Account__c == null || response == null) {
            return;
        }
        String street = safeGet(policy.Risk_Address__Street__s);
        String state = safeGet(policy.Risk_Address__StateCode__s);
        String postal = safeGet(policy.Risk_Address__PostalCode__s);

        Property__c property = createPropertyObject(response, policy.VRNA__Account__c);
        property.Property_Street__c = street;
        property.Property_Postal_Code__c = postal;
        property.Property_State__c = state;

        String propertyKey = (street + postal + state).replace(' ', '');
        if (Schema.sObjectType.Property__c.isCreateable() && Schema.sObjectType.Property__c.isUpdateable()) {
            RI_LookupPropertyHelper.createOrUpdateProperty(property, propertyKey);
        }
    }
}
