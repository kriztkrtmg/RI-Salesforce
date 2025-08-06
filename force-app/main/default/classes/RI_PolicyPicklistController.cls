/**
 * @description Controller for the policy picklist component
 */
public with sharing class RI_PolicyPicklistController {
    /**
     * @description Returns filtered Policy Type picklist values based on Department selection
     * @param department - The selected department value ('Personal' or 'Business')
     * @return List of Map containing filtered policy types
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getPolicyTypesForDepartment(String department) {
        List<Map<String, String>> policyTypes = new List<Map<String, String>>();

        try {
            if (String.isBlank(department)) {
                return policyTypes;
            }

            // Define the department to policy type mapping
            Map<String, List<String>> departmentToPolicyTypes = getDepartmentToPolicyTypeMapping();

            // Get the valid policy types for the selected department
            List<String> validPolicyTypes = departmentToPolicyTypes.get(department);

            if (validPolicyTypes != null && !validPolicyTypes.isEmpty()) {
                // Get all active policy type picklist values
                Schema.DescribeFieldResult fieldResult = VRNA__Policy__c.VRNA__Policy_Type__c.getDescribe();
                List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();

                // Filter based on our mapping
                for (Schema.PicklistEntry entry : picklistEntries) {
                    if (entry.isActive() && validPolicyTypes.contains(entry.getValue())) {
                        Map<String, String> option = new Map<String, String>();
                        option.put('label', entry.getLabel());
                        option.put('value', entry.getValue());
                        policyTypes.add(option);
                    }
                }
            }
        } catch (Exception e) {
            Logger.error('Error in getPolicyTypesForDepartment: ' + e.getMessage());
            throw new AuraHandledException('Error retrieving policy types: ' + e.getMessage());
        }

        return policyTypes;
    }

    /**
     * @description Alternative method that uses Salesforce's dependency matrix (if configured)
     * This method attempts to read the actual field dependencies from Salesforce
     * @param department - The selected department value
     * @return List of Map containing filtered policy types
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getPolicyTypesForDepartmentDynamic(String department) {
        List<Map<String, String>> policyTypes = new List<Map<String, String>>();

        try {
            if (String.isBlank(department)) {
                return policyTypes;
            }

            // Get field describe information
            Schema.DescribeFieldResult policyTypeField = VRNA__Policy__c.VRNA__Policy_Type__c.getDescribe();

            // Check if Policy Type field has a controller (is dependent)
            Schema.sObjectField controllerField = policyTypeField.getController();

            if (controllerField != null) {
                // This is a dependent picklist, use the dependency helper
                policyTypes = getDependentPicklistValues(department);
            } else {
                // No dependency configured, fall back to mapping approach
                policyTypes = getPolicyTypesForDepartment(department);
            }
        } catch (Exception e) {
            Logger.error('Error in getPolicyTypesForDepartmentDynamic: ' + e.getMessage());
            // Fall back to mapping approach if dynamic approach fails
            policyTypes = getPolicyTypesForDepartment(department);
        }

        return policyTypes;
    }

    /**
     * @description Helper method to get dependent picklist values using SOQL approach
     * @param department - The selected department value
     * @return List of Map containing filtered policy types
     */
    private static List<Map<String, String>> getDependentPicklistValues(String department) {
        List<Map<String, String>> policyTypes = new List<Map<String, String>>();

        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return policyTypes;
        }

        try {
            // Query existing records to understand the dependency pattern
            List<AggregateResult> existingPolicies = [
                SELECT VRNA__Policy_Type__c policyType
                FROM VRNA__Policy__c
                WHERE VRNA__Department__c = :department AND VRNA__Policy_Type__c != NULL
                GROUP BY VRNA__Policy_Type__c
                LIMIT 100
            ];

            Set<String> validPolicyTypes = new Set<String>();
            for (AggregateResult result : existingPolicies) {
                validPolicyTypes.add((String) result.get('policyType'));
            }

            // Get picklist labels for the valid values
            Schema.DescribeFieldResult fieldResult = VRNA__Policy__c.VRNA__Policy_Type__c.getDescribe();
            List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();

            for (Schema.PicklistEntry entry : picklistEntries) {
                if (entry.isActive() && validPolicyTypes.contains(entry.getValue())) {
                    Map<String, String> option = new Map<String, String>();
                    option.put('label', entry.getLabel());
                    option.put('value', entry.getValue());
                    policyTypes.add(option);
                }
            }

            // If no existing records found, fall back to mapping
            if (policyTypes.isEmpty()) {
                policyTypes = getPolicyTypesForDepartment(department);
            }
        } catch (Exception e) {
            Logger.error('Error in getDependentPicklistValues: ' + e.getMessage());
            // Fall back to mapping approach
            policyTypes = getPolicyTypesForDepartment(department);
        }

        return policyTypes;
    }

    /**
     * @description Defines the mapping between departments and their valid policy types
     * Update this mapping based on your business requirements
     * @return Map of department to list of valid policy types
     */
    private static Map<String, List<String>> getDepartmentToPolicyTypeMapping() {
        return new Map<String, List<String>>{
            'Personal' => new List<String>{
                'Auto Insurance',
                'Home Insurance',
                'Renters Insurance',
                'Life Insurance',
                'Health Insurance',
                'Travel Insurance',
                'Personal Umbrella',
                'Disability Insurance'
            },
            'Business' => new List<String>{
                'General Liability',
                'Professional Liability',
                'Product Liability',
                'Property Insurance',
                'Workers Compensation',
                'Cyber Liability',
                'Directors & Officers',
                'Employment Practices',
                'Commercial Auto',
                'Commercial Umbrella'
            }
        };
    }

    /**
     * @description Get all available departments
     * @return List of Map containing department options
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getDepartmentOptions() {
        List<Map<String, String>> departments = new List<Map<String, String>>();

        try {
            Schema.DescribeFieldResult fieldResult = VRNA__Policy__c.VRNA__Department__c.getDescribe();
            List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();

            for (Schema.PicklistEntry entry : picklistEntries) {
                if (entry.isActive()) {
                    Map<String, String> option = new Map<String, String>();
                    option.put('label', entry.getLabel());
                    option.put('value', entry.getValue());
                    departments.add(option);
                }
            }
        } catch (Exception e) {
            Logger.error('Error in getDepartmentOptions: ' + e.getMessage());
            throw new AuraHandledException('Error retrieving department options: ' + e.getMessage());
        }

        return departments;
    }

    /**
     * @description Utility method to validate if a policy type is valid for a department
     * @param department - The department to check
     * @param policyType - The policy type to validate
     * @return Boolean - True if valid combination, false otherwise
     */
    @AuraEnabled(cacheable=true)
    public static Boolean isValidPolicyTypeForDepartment(String department, String policyType) {
        if (String.isBlank(department) || String.isBlank(policyType)) {
            return false;
        }

        Map<String, List<String>> departmentToPolicyTypes = getDepartmentToPolicyTypeMapping();
        List<String> validPolicyTypes = departmentToPolicyTypes.get(department);

        return validPolicyTypes != null && validPolicyTypes.contains(policyType);
    }
}
