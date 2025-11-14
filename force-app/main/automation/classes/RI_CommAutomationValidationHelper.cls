/**
 * @description Helper class for Communication Automation validation operations
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationValidationHelper {
    /**
     * @description Validates a condition (where clause) against a target object and returns record count.
     * @param targetObject API name of the SObject (e.g., Account).
     * @param whereClause The condition to validate (without the WHERE keyword).
     * @param targetAgencies Comma-separated agency identifiers used for scoping.
     * @param targetProducers Comma-separated producer identifiers used for scoping.
     * @param ownerId Automation owner Id used when defaulting producer scope.
     * @return Condition validation result with status and record count.
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static RI_CommAutomationWrapperHelper.ConditionValidationResult validateCondition(
        String targetObject,
        String whereClause,
        String targetAgencies,
        String targetProducers,
        Id ownerId
    ) {
        try {
            if (String.isBlank(targetObject)) {
                return new RI_CommAutomationWrapperHelper.ConditionValidationResult(
                    false,
                    'Please select a Target Object first.',
                    0
                );
            }

            // Validate object exists
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(targetObject);
            if (sObjectType == null) {
                return new RI_CommAutomationWrapperHelper.ConditionValidationResult(
                    false,
                    'Unknown target object: ' + targetObject,
                    0
                );
            }

            // Process dynamic date expressions
            if (String.isNotBlank(whereClause)) {
                whereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);
            }

            Communication_Automation__c mockAutomation = new Communication_Automation__c(
                Target_Object__c = targetObject,
                Target_Agencies__c = targetAgencies,
                Target_Producers__c = targetProducers,
                OwnerId = ownerId
            );

            // Apply targeting filters first
            whereClause = RI_CommAutomationEligibilityHelper.applyAgencyProducerFilters(whereClause, mockAutomation);

            // Append communication flags for relevant objects
            String finalWhereClause = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(
                whereClause,
                targetObject
            );
            Logger.info('Final Where Clause for validation: ' + finalWhereClause);

            String countQuery = 'SELECT COUNT() FROM ' + targetObject;
            List<String> whereConditions = new List<String>();

            // Add the final where clause if provided
            if (String.isNotBlank(finalWhereClause)) {
                whereConditions.add('(' + finalWhereClause + ')');
            }

            // Combine all conditions
            if (!whereConditions.isEmpty()) {
                countQuery += ' WHERE ' + String.join(whereConditions, ' AND ');
            }

            String selectFields = 'Id';
            if (targetObject == 'VRNA__Policy__c') {
                selectFields += ', VRNA__House__c, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, VRNA__Agency__c';
            } else if (targetObject == 'Account') {
                selectFields += ', VRNA__Primary_Producer__c, Agency__c';
            }

            // Query records (limit to 1000 for validation)
            String recordQuery = countQuery.replace('COUNT()', selectFields) + ' LIMIT 1000';
            List<sObject> records = Database.query(recordQuery);

            Boolean skipProducerFilter = RI_CommAutomationUserPermissions.isSystemAdministrator();
            List<sObject> filteredRecords = RI_CommAutomationRecordFilterUtil.applyFilters(
                mockAutomation,
                records,
                skipProducerFilter,
                true // bypass user activation during validation previews
            );
            Integer recordCount = filteredRecords.size();
            Logger.saveLog();

            return new RI_CommAutomationWrapperHelper.ConditionValidationResult(
                true,
                'Condition is valid.',
                recordCount
            );
        } catch (Exception e) {
            return new RI_CommAutomationWrapperHelper.ConditionValidationResult(
                false,
                'Invalid condition: ' + e.getMessage(),
                0
            );
        }
    }

    /**
     * @description Convenience overload that validates conditions without targeting filters.
     * @param targetObject API name of the SObject (e.g., Account).
     * @param whereClause The condition to validate (without the WHERE keyword).
     * @return Condition validation result with status and record count.
     */
    public static RI_CommAutomationWrapperHelper.ConditionValidationResult validateCondition(
        String targetObject,
        String whereClause
    ) {
        return validateCondition(targetObject, whereClause, null, null, null);
    }

    /**
     * @description Checks for duplicate automation based on criteria.
     * @param targetObject The target object.
     * @param whereClause The where clause used by the automation.
     * @param lifecycleStage The lifecycle stage.
     * @param enableEmail Whether email is enabled.
     * @param enableSMS Whether SMS is enabled.
     * @param enableTask Whether task is enabled.
     * @param excludeAutomationId Automation ID to exclude from the check.
     * @param targetAgencies Comma-separated agency identifiers used for scoping.
     * @param targetProducers Comma-separated producer identifiers used for scoping.
     * @param ownerId Automation owner Id used when defaulting producer scope.
     * @return Map containing duplicate flag and metadata about matching automations.
     */
    @SuppressWarnings('PMD.ExcessiveParameterList, PMD.ApexSOQLInjection')
    public static Map<String, Object> checkDuplicateAutomation(
        String targetObject,
        String whereClause,
        String lifecycleStage,
        Boolean enableEmail,
        Boolean enableSMS,
        Boolean enableTask,
        String excludeAutomationId,
        String targetAgencies,
        String targetProducers,
        Id ownerId
    ) {
        try {
            Logger.info('=== CHECKING FOR DUPLICATE AUTOMATION ===');
            Logger.info('Target Object: ' + targetObject);
            Logger.info('Where Clause: ' + whereClause);
            Logger.info('Lifecycle Stage: ' + lifecycleStage);
            Logger.info('Enable Email: ' + enableEmail);
            Logger.info('Enable SMS: ' + enableSMS);
            Logger.info('Enable Task: ' + enableTask);

            if (String.isBlank(targetObject) || String.isBlank(whereClause)) {
                throw new AuraHandledException('Target Object and Where Clause are required for duplicate checking');
            }

            // Normalize the where clause for comparison
            String normalizedWhereClause = RI_CommunicationAutomationUtils.normalizeWhereClause(whereClause);
            Logger.info('Normalized Where Clause: ' + normalizedWhereClause);

            // Build the query to find existing automations with their communication types and agent/agency filters
            List<Communication_Automation__c> existingAutomations = buildExistingAutomationsQuery(
                targetObject,
                lifecycleStage,
                excludeAutomationId
            );
            Logger.info('Found ' + existingAutomations.size() + ' existing automations to check');

            List<Map<String, Object>> duplicates = findDuplicateAutomations(
                existingAutomations,
                normalizedWhereClause,
                enableEmail,
                enableSMS,
                enableTask,
                targetAgencies,
                targetProducers,
                ownerId
            );

            Map<String, Object> result = new Map<String, Object>();
            result.put('hasDuplicates', !duplicates.isEmpty());
            result.put('duplicates', duplicates);
            result.put('duplicateCount', duplicates.size());

            Logger.info('Duplicate check result: ' + result);
            Logger.saveLog();
            return result;
        } catch (Exception e) {
            Logger.error('Error checking for duplicate automation: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error checking for duplicate automation: ' + e.getMessage());
        }
    }

    /**
     * @description Convenience overload that checks duplicates without targeting context.
     * @param targetObject The target object.
     * @param whereClause The where clause used by the automation.
     * @param lifecycleStage The lifecycle stage.
     * @param enableEmail Whether email is enabled.
     * @param enableSMS Whether SMS is enabled.
     * @param enableTask Whether task is enabled.
     * @param excludeAutomationId Automation ID to exclude from the check.
     * @return Map containing duplicate flag and metadata about matching automations.
     */
    public static Map<String, Object> checkDuplicateAutomation(
        String targetObject,
        String whereClause,
        String lifecycleStage,
        Boolean enableEmail,
        Boolean enableSMS,
        Boolean enableTask,
        String excludeAutomationId
    ) {
        return checkDuplicateAutomation(
            targetObject,
            whereClause,
            lifecycleStage,
            enableEmail,
            enableSMS,
            enableTask,
            excludeAutomationId,
            null,
            null,
            null
        );
    }

    /**
     * @description Finds duplicate automations based on where clause and communication types.
     * @param existingAutomations List of existing automations to check.
     * @param normalizedWhereClause The normalized where clause to compare against.
     * @param enableEmail Whether email is enabled in the new automation.
     * @param enableSMS Whether SMS is enabled in the new automation.
     * @param enableTask Whether task is enabled in the new automation.
     * @param targetAgencies Comma-separated agency identifiers used for scoping.
     * @param targetProducers Comma-separated producer identifiers used for scoping.
     * @param ownerId Automation owner Id used when defaulting producer scope.
     * @return List of duplicate automation information maps.
     */
    private static List<Map<String, Object>> findDuplicateAutomations(
        List<Communication_Automation__c> existingAutomations,
        String normalizedWhereClause,
        Boolean enableEmail,
        Boolean enableSMS,
        Boolean enableTask,
        String targetAgencies,
        String targetProducers,
        Id ownerId
    ) {
        List<Map<String, Object>> duplicates = new List<Map<String, Object>>();

        for (Communication_Automation__c automation : existingAutomations) {
            if (
                String.isNotBlank(automation.Where_Clause__c) &&
                RI_CommunicationAutomationUtils.normalizeWhereClause(automation.Where_Clause__c)
                    .equals(normalizedWhereClause)
            ) {
                // Check if communication types match
                Boolean hasEmail = !automation.Email_Automations__r.isEmpty();
                Boolean hasSMS = !automation.SMS_Automations__r.isEmpty();
                Boolean hasTask = !automation.Task_Automations__r.isEmpty();

                // Only consider it a duplicate if ALL communication types match
                Boolean isDuplicate = (hasEmail == enableEmail) && (hasSMS == enableSMS) && (hasTask == enableTask);

                if (isDuplicate) {
                    Map<String, Object> duplicateInfo = buildDuplicateInfo(automation, hasEmail, hasSMS, hasTask);
                    duplicates.add(duplicateInfo);
                }
            }
        }

        return duplicates;
    }

    /**
     * @description Builds duplicate information map for an automation
     * @param automation The automation record
     * @param hasEmail Whether the automation has email
     * @param hasSMS Whether the automation has SMS
     * @param hasTask Whether the automation has task
     * @return Map<String, Object> The duplicate information map
     */
    private static Map<String, Object> buildDuplicateInfo(
        Communication_Automation__c automation,
        Boolean hasEmail,
        Boolean hasSMS,
        Boolean hasTask
    ) {
        Map<String, Object> duplicateInfo = new Map<String, Object>();
        duplicateInfo.put('id', automation.Id);
        duplicateInfo.put('name', automation.Name);
        duplicateInfo.put('lifecycleStage', automation.Lifecycle_Stage__c);
        duplicateInfo.put('isActive', automation.Is_Active__c);
        duplicateInfo.put('createdDate', automation.CreatedDate);
        duplicateInfo.put('whereClause', automation.Where_Clause__c);
        duplicateInfo.put('hasEmail', hasEmail);
        duplicateInfo.put('hasSMS', hasSMS);
        duplicateInfo.put('hasTask', hasTask);
        return duplicateInfo;
    }

    /**
     * @description Builds and executes the query to find existing automations
     * @param targetObject The target object to filter by
     * @param lifecycleStage The lifecycle stage to filter by (optional)
     * @param excludeAutomationId The automation ID to exclude (optional)
     * @return List<Communication_Automation__c> List of existing automations
     */
    private static List<Communication_Automation__c> buildExistingAutomationsQuery(
        String targetObject,
        String lifecycleStage,
        String excludeAutomationId
    ) {
        // Base query with required fields
        String baseQuery =
            'SELECT Id, Name, Target_Object__c, Lifecycle_Stage__c, Where_Clause__c, Is_Active__c, CreatedDate, ' +
            '(SELECT Id FROM Email_Automations__r), ' +
            '(SELECT Id FROM SMS_Automations__r), ' +
            '(SELECT Id FROM Task_Automations__r) ' +
            'FROM Communication_Automation__c ' +
            'WHERE Target_Object__c = :targetObject';

        // Build query based on conditions
        if (String.isNotBlank(lifecycleStage) && String.isNotBlank(excludeAutomationId)) {
            // Both lifecycle stage and exclude ID provided
            String query =
                baseQuery +
                ' AND Lifecycle_Stage__c = :lifecycleStage AND Id != :excludeAutomationId ORDER BY CreatedDate DESC';
            Logger.info('Excluding automation ID: ' + excludeAutomationId);
            return Database.query(query);
        } else if (String.isNotBlank(lifecycleStage)) {
            // Only lifecycle stage provided
            String query = baseQuery + ' AND Lifecycle_Stage__c = :lifecycleStage ORDER BY CreatedDate DESC';
            return Database.query(query);
        } else if (String.isNotBlank(excludeAutomationId)) {
            // Only exclude ID provided
            String query = baseQuery + ' AND Id != :excludeAutomationId ORDER BY CreatedDate DESC';
            Logger.info('Excluding automation ID: ' + excludeAutomationId);
            return Database.query(query);
        } else {
            // No additional filters
            String query = baseQuery + ' ORDER BY CreatedDate DESC';
            return Database.query(query);
        }
    }
}
