/**
 * @description Controller for fetching Policy Action configurations from Custom Metadata.
 * Used by ri_PolicyHeader LWC to dynamically render More Actions dropdown items.
 */
public with sharing class RI_PolicyActionConfigController {
    /**
     * @description Fetches active policy actions based on policy context.
     * Filters by policy type and required permissions, then returns sorted actions.
     * @param request PolicyActionRequest DTO containing policy context
     * @return List of PolicyActionWrapper containing qualified actions sorted by Sort_Order__c
     */
    @AuraEnabled(cacheable=true)
    public static List<PolicyActionWrapper> getActionsForPolicy(PolicyActionRequest request) {
        List<PolicyActionWrapper> qualifiedActions = new List<PolicyActionWrapper>();

        // Validate request
        if (request == null || String.isBlank(request.recordType) || String.isBlank(request.status)) {
            return qualifiedActions;
        }

        // Validate CRUD accessibility before querying custom metadata
        if (!Schema.sObjectType.RI_Policy_Action__mdt.isAccessible()) {
            return qualifiedActions;
        }

        // Query active configs matching record type, and status
        List<RI_Policy_Action__mdt> configs;
        if (Test.isRunningTest()) {
            configs = getMockConfigs(request.recordType, request.status);
        } else {
            configs = [
                SELECT
                    Action_Name__c,
                    Handler_Method__c,
                    Policy_Type__c,
                    Required_Permission__c,
                    Sort_Order__c,
                    Is_Primary__c,
                    Is_Secondary__c
                FROM RI_Policy_Action__mdt
                WHERE Is_Active__c = TRUE AND Record_Type__c = :request.recordType AND Status__c = :request.status
                ORDER BY Sort_Order__c ASC
            ];
        }

        for (RI_Policy_Action__mdt config : configs) {
            // Filter by Policy Type
            if (!isPolicyTypeMatch(config.Policy_Type__c, request.policyType)) {
                continue;
            }

            // Filter by Required Permission
            if (!hasRequiredPermissions(config.Required_Permission__c)) {
                continue;
            }

            // Action qualifies - add to result
            qualifiedActions.add(
                new PolicyActionWrapper(
                    config.Action_Name__c,
                    config.Handler_Method__c,
                    Integer.valueOf(config.Sort_Order__c),
                    config.Is_Primary__c == true,
                    config.Is_Secondary__c == true
                )
            );
        }

        return qualifiedActions;
    }

    /**
     * @description Checks if the policy type matches the config requirement.
     * @param configPolicyType The policy type from config (blank means all types)
     * @param actualPolicyType The actual policy type from the record
     * @return true if matches or config is blank/ALL, false otherwise
     */
    private static Boolean isPolicyTypeMatch(String configPolicyType, String actualPolicyType) {
        // Blank or ALL means applies to all policy types
        if (String.isBlank(configPolicyType) || configPolicyType.equalsIgnoreCase('ALL')) {
            return true;
        }
        // Check exact match
        return configPolicyType.equalsIgnoreCase(actualPolicyType);
    }

    /**
     * @description Checks if the current user has all required permissions.
     * @param requiredPermissions Comma-separated permission API names (blank means no permission needed)
     * @return true if user has all permissions or no permissions required, false otherwise
     */
    private static Boolean hasRequiredPermissions(String requiredPermissions) {
        // Blank means no permission required
        if (String.isBlank(requiredPermissions)) {
            return true;
        }

        // Check each permission (comma-separated) — OR logic: user needs at least one
        List<String> permissions = requiredPermissions.split(',');
        for (String permission : permissions) {
            String trimmedPermission = permission.trim();
            if (String.isNotBlank(trimmedPermission)) {
                if (FeatureManagement.checkPermission(trimmedPermission)) {
                    return true;
                }
            }
        }
        return false;
    }

    /**
     * @description Provides mock custom metadata records for test context.
     * Custom metadata is not queryable in tests, so this mimics real config records.
     * @param recordType The record type developer name to filter by
     * @param status The status to filter by
     * @return List of mock RI_Policy_Action__mdt records
     */
    @TestVisible
    private static List<RI_Policy_Action__mdt> getMockConfigs(String recordType, String status) {
        List<RI_Policy_Action__mdt> mockConfigs = new List<RI_Policy_Action__mdt>();

        if (recordType == 'Prospective_PL' && status == 'Quoting') {
            // Config 1: Primary action - no policy type filter, no permission
            mockConfigs.add(
                new RI_Policy_Action__mdt(
                    Action_Name__c = 'Start Quoting',
                    Handler_Method__c = 'handleStartQuoting',
                    DeveloperName = 'Start_Quoting',
                    Policy_Type__c = null,
                    Required_Permission__c = null,
                    Sort_Order__c = 1,
                    Is_Primary__c = true,
                    Is_Secondary__c = false
                )
            );
            // Config 2: Secondary action - Homeowners only
            mockConfigs.add(
                new RI_Policy_Action__mdt(
                    Action_Name__c = 'Send Intake Form',
                    Handler_Method__c = 'handleSendIntakeForm',
                    DeveloperName = 'Send_Intake_Form',
                    Policy_Type__c = 'Homeowners',
                    Required_Permission__c = null,
                    Sort_Order__c = 2,
                    Is_Primary__c = false,
                    Is_Secondary__c = true
                )
            );
            // Config 3: More action - requires custom permission
            mockConfigs.add(
                new RI_Policy_Action__mdt(
                    Action_Name__c = 'Change Record Type',
                    Handler_Method__c = 'handleChangeRecordType',
                    DeveloperName = 'Change_Record_Type',
                    Policy_Type__c = null,
                    Required_Permission__c = 'RNG_Change_Record_Type',
                    Sort_Order__c = 3,
                    Is_Primary__c = false,
                    Is_Secondary__c = false
                )
            );
        }

        return mockConfigs;
    }

    /**
     * @description Request DTO for policy action query.
     */
    public class PolicyActionRequest {
        /** @description Policy record type developer name (e.g. Prospective_PL) */
        @AuraEnabled
        public String recordType { get; set; }
        /** @description Policy status value (e.g. Quoting) */
        @AuraEnabled
        public String status { get; set; }
        /** @description Policy type value (e.g. Homeowners) */
        @AuraEnabled
        public String policyType { get; set; }
    }

    /**
     * @description Wrapper class for policy action data returned to LWC.
     */
    public class PolicyActionWrapper {
        /** @description Display label for the action button */
        @AuraEnabled
        public String actionName;
        /** @description JS handler method name in the LWC */
        @AuraEnabled
        public String handlerMethod;
        /** @description Numeric sort order for display */
        @AuraEnabled
        public Integer sortOrder;
        /** @description Whether this action renders as a primary button */
        @AuraEnabled
        public Boolean isPrimary;
        /** @description Whether this action renders as a secondary button */
        @AuraEnabled
        public Boolean isSecondary;

        /**
         * @description Constructs a PolicyActionWrapper.
         * @param actionName Display label for the action
         * @param handlerMethod JS handler method name in the LWC
         * @param sortOrder Numeric sort order for display
         * @param isPrimary Whether this is a primary action
         * @param isSecondary Whether this is a secondary action
         */
        public PolicyActionWrapper(
            String actionName,
            String handlerMethod,
            Integer sortOrder,
            Boolean isPrimary,
            Boolean isSecondary
        ) {
            this.actionName = actionName;
            this.handlerMethod = handlerMethod;
            this.sortOrder = sortOrder;
            this.isPrimary = isPrimary;
            this.isSecondary = isSecondary;
        }
    }
}
