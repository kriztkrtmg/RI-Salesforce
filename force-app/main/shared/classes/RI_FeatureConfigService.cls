/**
 * @description Generic service for checking feature availability by state, department, and LOB (coverage type).
 *              Reads from RI_Feature_Config__mdt Custom Metadata Type.
 *              Each record is one feature config with enabled department, enabled LOB (policy coverage type),
 *              comma-separated states, and bypass checkboxes for all departments, LOBs, and states.
 *              Enabled_For_All_Departments__c checked = applies to all departments.
 *              Enabled_For_All_LOBs__c checked = applies to all LOBs (policy coverage types).
 *              Multiple combinations require multiple records.
 * @author      Ranjan
 * @date        2026-03-20
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_FeatureConfigService {
    private static Map<String, List<RI_Feature_Config__mdt>> configCache = new Map<String, List<RI_Feature_Config__mdt>>();
    @TestVisible
    private static List<RI_Feature_Config__mdt> mockConfigs;

    /**
     * @description Checks if a feature is enabled for a given state, department, and LOB.
     * @param featureName The name of the feature to check.
     * @param departmentType The department type to check.
     * @param lobType The LOB type to check.
     * @param state The state to check.
     * @return True if the feature is enabled for the given criteria, false otherwise.
     */
    public static Boolean isFeatureEnabledForState(
        String featureName,
        String departmentType,
        String lobType,
        String state
    ) {
        if (String.isBlank(featureName)) {
            return false;
        }

        RI_Feature_Config__mdt config = findConfigForFeature(featureName, departmentType, lobType);
        if (config == null) {
            return false;
        }

        return config.Enabled_For_All_States__c == true || isValueInList(state, config.Enabled_States__c);
    }

    /**
     * @description Returns per-config availability rows for a feature, preserving the relationship
     *              between department, LOB, and enabled states for each configuration record.
     * @param featureName The name of the feature.
     * @return A list of FeatureAvailabilityRow objects, one per config record.
     */
    public static List<FeatureAvailabilityRow> getFeatureAvailability(String featureName) {
        List<FeatureAvailabilityRow> rows = new List<FeatureAvailabilityRow>();
        if (String.isBlank(featureName)) {
            return rows;
        }

        for (RI_Feature_Config__mdt config : getConfigs(featureName)) {
            FeatureAvailabilityRow row = new FeatureAvailabilityRow();
            row.department = config.Enabled_For_All_Departments__c == true
                ? 'All'
                : safe(config.Enabled_Departments__c);
            row.lob = config.Enabled_For_All_LOBs__c == true ? 'All' : safe(config.Enabled_LOBs__c);
            row.states = config.Enabled_For_All_States__c == true ? 'All States' : safe(config.Enabled_States__c);
            rows.add(row);
        }

        return rows;
    }

    private static String safe(String val) {
        return val != null ? val.trim() : '';
    }

    public class FeatureAvailabilityRow {
        @AuraEnabled
        public String department;
        @AuraEnabled
        public String lob;
        @AuraEnabled
        public String states;
    }

    /**
     * @description For testing purposes only - allows injection of mock config data without relying on actual Custom Metadata records.
     * @param featureName The name of the feature for which to retrieve configs.
     * @return A list of config records for the specified feature.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static List<RI_Feature_Config__mdt> getConfigs(String featureName) {
        if (mockConfigs != null) {
            List<RI_Feature_Config__mdt> filtered = new List<RI_Feature_Config__mdt>();
            for (RI_Feature_Config__mdt c : mockConfigs) {
                if (c.Feature_Name__c == featureName) {
                    filtered.add(c);
                }
            }
            return filtered;
        }

        if (configCache.containsKey(featureName)) {
            return configCache.get(featureName);
        }

        // Custom Metadata Types are read-only and accessible to all users — no CRUD check needed
        List<RI_Feature_Config__mdt> configs = [
            SELECT
                Feature_Name__c,
                Enabled_Departments__c,
                Enabled_For_All_Departments__c,
                Enabled_LOBs__c,
                Enabled_For_All_LOBs__c,
                Enabled_States__c,
                Enabled_For_All_States__c
            FROM RI_Feature_Config__mdt
            WHERE Feature_Name__c = :featureName
        ];
        configCache.put(featureName, configs);
        return configs;
    }

    /**
     * @description Finds the best matching config record for the given feature, department, and LOB.
     *              Scoring: +1 for department match or all-departments, +1 for LOB match or all-LOBs. Max score = 4.
     * @param featureName The name of the feature to find.
     * @param departmentType The department type to match.
     * @param lobType The LOB type to match.
     * @return The best matching config record, or null if no match found.
     */
    private static RI_Feature_Config__mdt findConfigForFeature(
        String featureName,
        String departmentType,
        String lobType
    ) {
        List<RI_Feature_Config__mdt> configs = getConfigs(featureName);
        if (configs.isEmpty()) {
            return null;
        }

        RI_Feature_Config__mdt bestMatch = null;
        Integer bestScore = -1;

        for (RI_Feature_Config__mdt config : configs) {
            Integer score = scoreConfig(config, departmentType, lobType);
            if (score > bestScore) {
                bestScore = score;
                bestMatch = config;
                if (score == 4) {
                    return bestMatch;
                }
            }
        }

        return bestMatch;
    }

    /**
     * @description Scores a config record based on how well it matches the given department and LOB.
     *              Returns -1 if it doesn't match, otherwise returns a score from 0 to 4.
     * @param config The config record to score.
     * @param departmentType The department type to match.
     * @param lobType The LOB type to match.
     * @return An integer score representing the match quality, or -1 if no match.
     */
    private static Integer scoreConfig(RI_Feature_Config__mdt config, String departmentType, String lobType) {
        Boolean deptAll = config.Enabled_For_All_Departments__c == true;
        Boolean lobAll = config.Enabled_For_All_LOBs__c == true;
        Boolean deptMatch = !deptAll && isValueInList(departmentType, config.Enabled_Departments__c);
        Boolean lobMatch = !lobAll && isValueInList(lobType, config.Enabled_LOBs__c);

        if (!(deptAll || deptMatch) || !(lobAll || lobMatch)) {
            return -1;
        }

        return (deptMatch ? 2 : 1) + (lobMatch ? 2 : 1);
    }

    /**
     * @description Utility method to check if a value is in a comma-separated list (case-insensitive).
     * @param value The value to check.
     * @param commaSeparatedList The comma-separated list of values.
     * @return True if the value is in the list, false otherwise.
     */
    private static Boolean isValueInList(String value, String commaSeparatedList) {
        if (String.isBlank(value) || String.isBlank(commaSeparatedList)) {
            return false;
        }
        Set<String> values = new Set<String>();
        for (String item : commaSeparatedList.split(',')) {
            values.add(item.trim().toUpperCase());
        }
        return values.contains(value.trim().toUpperCase());
    }
}
