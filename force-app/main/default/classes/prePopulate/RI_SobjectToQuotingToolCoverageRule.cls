/**
 * @description This class manages the mapping between Salesforce object fields and quoting tool coverage rules.
 * It provides functionality to map coverage fields from different Salesforce objects (PL Coverage and PL Vehicle Coverage)
 * to their corresponding quoting tool identifiers.
 *
 * @author Tridev Rai
 * @since 2025-05-15
 * @lastModified 2025-05-15
 */
public with sharing class RI_SobjectToQuotingToolCoverageRule {
    /** @description Salesforce object name for PL Coverage */
    public static final String PL_COVERAGE = 'VRNA__PL_Coverage_Options__c';

    /** @description Salesforce object name for PL Vehicle Coverage */
    public static final String PL_VEHICLE_COVERAGE = 'VRNA__PL_Vehicle__c';

    /** @description Mapping of PL Coverage fields to their corresponding quoting tool identifiers */
    public static final Map<String, String> PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE = new Map<String, String>();

    /** @description Mapping of PL Vehicle Coverage fields to their corresponding quoting tool identifiers */
    public static final Map<String, String> PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE = new Map<String, String>();

    /** @description Complete mapping of all Salesforce coverage fields to their quoting tool identifiers */
    public static final Map<String, Map<String, String>> FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE = new Map<String, Map<String, String>>();

    /** @description Mapping of complex keys that require special handling due to interdependencies */
    public static final Map<String, String> COMPLEX_KEYS = new Map<String, String>();

    static {
        // Bodily Injury Liability Each Person and Bodily Injury Liability Each Accident are complex keys.
        // they are related to each other and need to be prefilled together.
        COMPLEX_KEYS.put(
            'VRNA__Bodily_Injury_Liability_Each_Person__c',
            'VRNA__Bodily_Injury_Liability_Each_Person__c,VRNA__Bodily_Injury_Liability_Each_Accident__c'
        );
        COMPLEX_KEYS.put(
            'VRNA__Bodily_Injury_Liability_Each_Accident__c',
            'VRNA__Bodily_Injury_Liability_Each_Person__c,VRNA__Bodily_Injury_Liability_Each_Accident__c'
        );

        // PL_COVERAGE contains all the coverage fields
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(
            'VRNA__Medical_Expenses_Each_Person__c',
            'SAGE_PLAUTO_COVERAGE_00015'
        );
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(
            'VRNA__Bodily_Injury_Liability_Each_Person__c, VRNA__Bodily_Injury_Liability_Each_Accident__c',
            'SAGE_PLAUTO_COVERAGE_00003'
        );
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Uninsured_Motorist_PD__c', 'SAGE_PLAUTO_COVERAGE_00034');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(
            'VRNA__Property_Damage_Liability__c',
            'SAGE_PLAUTO_COVERAGE_00020'
        );
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Income_Loss_Each_Person__c', 'SAGE_EZLYNX_AUTO_0445');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Basic_Reparations_Benefits__c', 'SAGE_EZLYNX_AUTO_0447');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Additional_PIP__c', 'SAGE_PLAUTO_COVERAGE_00037');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__OtherStructures_LimitAmount__c', 'SAGEPLHOME0107');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Personal_Liability_Each_Occurrence__c', 'SAGEPLHOME0110');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Named_Hurricane_Deductible__c', 'SAGE_EZLYNX_HOME_0091');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Wind_Hail_Deductible__c', 'SAGEPLHOME0114');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__PersonalProperty_LimitAmount__c', 'SAGEPLHOME0108');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Dwelling_LimitAmount__c', 'SAGEPLHOME0106');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Medical_Payments_Each_Person__c', 'SAGEPLHOME0111');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__LossOfUse_LimitAmount__c', 'SAGEPLHOME0109');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Replacement_Cost_Dwelling__c', 'SAGE_EZLYNX_HOME_0044');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Theft_Deductible__c', 'SAGE_EZLYNX_HOME_0046');

        // PL_VEHICLE_COVERAGE contains all the vehicle coverage fields
        PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(
            'VRNA__Vehicle_Comprehensive_DeductibleAmount__c',
            'SAGE_PLAUTO_COVERAGE_00005'
        );
        PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(
            'VRNA__Vehicle_Collision_DeductibleAmount__c',
            'SAGE_PLAUTO_COVERAGE_00004'
        );
        PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(
            'VRNA__Vehicle_TowingAndLabour_LimitAmount__c',
            'SAGE_PLAUTO_COVERAGE_00022'
        );

        // FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE
        FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(PL_COVERAGE, PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE);
        FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(
            PL_VEHICLE_COVERAGE,
            PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE
        );
    }

    /**
     * @description Retrieves a map of Salesforce object names and their respective coverage fields.
     * @return Map<String,Set<String>> A map where keys are Salesforce object names and values are sets of field names.
     */
    public static Map<String, Set<String>> getSObjectNameAndRespectiveFields() {
        Map<String, Set<String>> sObjectNameAndRespectiveFields = new Map<String, Set<String>>();
        for (String sObjectName : FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.keySet()) {
            sObjectNameAndRespectiveFields.put(
                sObjectName,
                FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.get(sObjectName).keySet()
            );
        }
        return sObjectNameAndRespectiveFields;
    }

    /**
     * @description Retrieves a complete mapping of all coverage fields to their quoting tool identifiers.
     * @return Map<String,String> A map where keys are field names and values are quoting tool identifiers.
     */
    public static Map<String, String> getFullCoverageFieldsToQuotingToolMappingRule() {
        Map<String, String> fullCoverageFieldsToQuotingToolMappingRule = new Map<String, String>();
        for (String sObjectName : FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.keySet()) {
            fullCoverageFieldsToQuotingToolMappingRule.putAll(
                FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.get(sObjectName)
            );
        }
        return fullCoverageFieldsToQuotingToolMappingRule;
    }

    /**
     * @description Sanitizes a field key by checking if it's part of a complex key mapping.
     * Complex keys are fields that need to be handled together due to interdependencies.
     * @param key The field key to sanitize
     * @return String The sanitized key, which may be a comma-separated list of related fields
     */
    public static String sanitizeKey(String key) {
        if (COMPLEX_KEYS.containsKey(key)) {
            return COMPLEX_KEYS.get(key);
        }
        return key;
    }
}
