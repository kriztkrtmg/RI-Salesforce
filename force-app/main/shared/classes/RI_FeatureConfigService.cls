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
