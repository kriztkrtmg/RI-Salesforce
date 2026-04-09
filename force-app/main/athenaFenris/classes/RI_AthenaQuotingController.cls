/**
 * @description Controller that saves Fenris-enriched vehicle and driver data to an Account
 *              so the standard quoting flow can pick them up via the existing selectors.
 *              Delegates to RI_LookupPersistAutoData and RI_LookupPersistVehicleHelper which
 *              already handle deduplication, field mapping, and CRUD checks.
 * @group Athena
 * @author Sumee
 * @last modified on  : 04-08-2026
 * @last modified by  : Sumee
 * last modified reason: added mapMemberCode() to translate Fenris member code values
 *                      (e.g. "01", "02") to valid Member_Code__c picklist labels.
 *                      Date format handling owned by RI_LookupPersistAutoData.parseToSFDate.
 */
public with sharing class RI_AthenaQuotingController {
    /**
     * @description Maps Fenris member code values to valid Member_Code__c picklist values.
     *              Fenris sends numeric codes ("01", "02") or full labels.
     *              The map covers both so either format is handled safely.
     */
    private static final Map<String, String> MEMBER_CODE_MAP = new Map<String, String>{
        '01' => 'Primary Household Member',
        '02' => 'Secondary Household Member',
        '03' => 'Additional Household Member',
        'Primary Household Member' => 'Primary Household Member',
        'Secondary Household Member' => 'Secondary Household Member',
        'Additional Household Member' => 'Additional Household Member'
    };

    /**
     * @description Saves Fenris vehicle and driver data as Vehicle__c / Driver__c records
     *              on the given Account by converting the raw Athena/Fenris JSON into the
     *              existing RI_Lookup_Auto_Prefill_Response_DTO and delegating persistence
     *              to RI_LookupPersistAutoData.
     * @param accountId The Account Id to associate assets with.
     * @param vehiclesJson JSON array of Fenris vehicle objects (may be null).
     * @param driversJson JSON array of Fenris driver objects (may be null).
     */
    @AuraEnabled
    public static void saveFenrisAssetsToAccount(Id accountId, String vehiclesJson, String driversJson) {
        if (accountId == null) {
            throw new AuraHandledException('Account Id is required.');
        }

        try {
            RI_Lookup_Auto_Prefill_Response_DTO dto = new RI_Lookup_Auto_Prefill_Response_DTO();
            dto.vehicles = String.isNotBlank(vehiclesJson)
                ? buildVehicleDTOs(vehiclesJson)
                : new List<RI_Lookup_Auto_Prefill_Response_DTO.Vehicle>();
            dto.drivers = String.isNotBlank(driversJson)
                ? buildDriverDTOs(driversJson)
                : new List<RI_Lookup_Auto_Prefill_Response_DTO.Driver>();

            RI_LookupPersistAutoData.persistAutoPrefillDetails(dto, accountId);
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Failed to save Fenris assets: ' + e.getMessage());
        }
    }

    /**
     * @description Creates or updates a Property__c asset from Athena home/flood `supporting_details` JSON
     *              (property, valuation, mortgage), keyed to the Account shipping address Unique_Key__c.
     * @param accountId Account Id for the property master-detail.
     * @param policyId Optional VRNA policy Id to associate (new cross-sell policy).
     * @param supportingDetailsJson JSON object matching recommendation supporting_details for home/flood.
     */
    @AuraEnabled
    public static void saveCrossSellHomeProperty(Id accountId, Id policyId, String supportingDetailsJson) {
        try {
            RI_AthenaCrossSellPropertyService.upsertFromSupportingDetails(accountId, policyId, supportingDetailsJson);
        } catch (IllegalArgumentException e) {
            throw new AuraHandledException(e.getMessage());
        } catch (Exception e) {
            throw new AuraHandledException('Failed to save property from recommendations: ' + e.getMessage());
        }
    }

    // ─── JSON → DTO Conversion ─────────────────────────────────────────

    /**
     * @description Converts raw Fenris vehicle JSON array into typed DTOs.
     * @param vehiclesJson JSON array string from the Athena recommendation response.
     * @return List of Vehicle DTOs compatible with RI_LookupPersistVehicleHelper.
     */
    private static List<RI_Lookup_Auto_Prefill_Response_DTO.Vehicle> buildVehicleDTOs(String vehiclesJson) {
        List<RI_Lookup_Auto_Prefill_Response_DTO.Vehicle> result = new List<RI_Lookup_Auto_Prefill_Response_DTO.Vehicle>();
        List<Object> rawList = (List<Object>) JSON.deserializeUntyped(vehiclesJson);

        if (rawList == null || rawList.isEmpty()) {
            return result;
        }

        for (Object item : rawList) {
            Map<String, Object> m = (Map<String, Object>) item;
            RI_Lookup_Auto_Prefill_Response_DTO.Vehicle v = new RI_Lookup_Auto_Prefill_Response_DTO.Vehicle();
            v.vin = str(m, 'vin');
            v.make = str(m, 'make');
            v.model = str(m, 'model');
            v.year = str(m, 'year');
            v.confidence = intVal(m, 'confidence');
            v.vehicleUsageCode = str(m, 'vehicle_usage_code');
            v.fuelType = str(m, 'fuel_type');
            v.annualMileage = intVal(m, 'annual_mileage');
            v.marketValue = intVal(m, 'market_value');
            v.vehicleColor = str(m, 'vehicle_color');
            v.vehicleTrim = str(m, 'vehicle_trim');
            v.registeredState = str(m, 'registered_state');
            v.bodyType = str(m, 'body_type');
            v.driveSystem = str(m, 'drive_system');
            v.ownershipType = coalesce(str(m, 'ownership'), str(m, 'lease_status'));
            v.leaseIndicator = boolVal(m, 'lease_indicator');
            result.add(v);
        }

        return result;
    }

    /**
     * @description Converts raw Fenris driver JSON array into typed DTOs.
     *              Member codes are mapped via MEMBER_CODE_MAP so numeric Fenris codes
     *              ("01", "02") are translated to valid Member_Code__c picklist labels.
     *              Unmappable codes are set to null so the insert never fails on a
     *              restricted picklist.
     *              Date strings are passed through as-is — RI_LookupPersistAutoData
     *              .parseToSFDate handles both MM/dd/yyyy and yyyy-MM-dd formats.
     * @param driversJson JSON array string from the Athena recommendation response.
     * @return List of Driver DTOs compatible with RI_LookupPersistAutoData.
     */
    private static List<RI_Lookup_Auto_Prefill_Response_DTO.Driver> buildDriverDTOs(String driversJson) {
        List<RI_Lookup_Auto_Prefill_Response_DTO.Driver> result = new List<RI_Lookup_Auto_Prefill_Response_DTO.Driver>();
        List<Object> rawList = (List<Object>) JSON.deserializeUntyped(driversJson);

        if (rawList == null || rawList.isEmpty()) {
            return result;
        }

        for (Object item : rawList) {
            Map<String, Object> m = (Map<String, Object>) item;
            RI_Lookup_Auto_Prefill_Response_DTO.Driver d = new RI_Lookup_Auto_Prefill_Response_DTO.Driver();
            d.firstName = coalesce(str(m, 'first_name'), str(m, 'firstName'));
            d.lastName = coalesce(str(m, 'last_name'), str(m, 'lastName'));
            d.middleName = coalesce(str(m, 'middle_name'), str(m, 'middleName'));
            d.gender = str(m, 'gender');
            d.maritalStatus = coalesce(str(m, 'marital_status'), str(m, 'maritalStatus'));
            // Pass date strings through as-is — parseToSFDate in RI_LookupPersistAutoData
            // handles both MM/dd/yyyy (Fenris native) and yyyy-MM-dd (ISO) formats
            d.dateOfBirth = coalesce(str(m, 'date_of_birth'), str(m, 'dateOfBirth'));
            d.verificationDate = coalesce(str(m, 'verification_date'), str(m, 'verificationDate'));
            // FIX: map Fenris numeric codes to valid picklist labels; null if unmappable
            d.memberCode = mapMemberCode(coalesce(str(m, 'member_code'), str(m, 'memberCode')));
            result.add(d);
        }

        return result;
    }

    // ─── Helpers ───────────────────────────────────────────────────────

    /**
     * @description Translates a raw Fenris member code to a valid Member_Code__c
     *              picklist value. Returns null for blank or unrecognised values so
     *              the field is simply skipped rather than causing a restricted
     *              picklist DML failure.
     * @param rawCode Raw member code from Fenris (e.g. "01", "Primary Household Member").
     * @return Valid picklist label, or null if not mappable.
     */
    private static String mapMemberCode(String rawCode) {
        if (String.isBlank(rawCode)) {
            return null;
        }
        return MEMBER_CODE_MAP.get(rawCode); // returns null automatically if key not found
    }

    private static String str(Map<String, Object> m, String key) {
        Object val = m.get(key);
        return val != null ? String.valueOf(val) : null;
    }

    private static Integer intVal(Map<String, Object> m, String key) {
        Object val = m.get(key);
        if (val == null) {
            return null;
        }
        try {
            return Integer.valueOf(String.valueOf(val));
        } catch (Exception e) {
            return null;
        }
    }

    private static Boolean boolVal(Map<String, Object> m, String key) {
        Object val = m.get(key);
        if (val == null) {
            return null;
        }
        if (val instanceof Boolean) {
            return (Boolean) val;
        }
        return Boolean.valueOf(String.valueOf(val));
    }

    private static String coalesce(String a, String b) {
        return String.isNotBlank(a) ? a : b;
    }
}
