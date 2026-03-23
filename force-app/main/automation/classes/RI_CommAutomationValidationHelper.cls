/**
 * @description Helper class for Communication Automation validation operations
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationValidationHelper {
    /**
     * @description Encapsulates query context for validation previews shared between helpers.
     */
    @SuppressWarnings('PMD.ExcessivePublicCount')
    public class ValidationPreviewQuery {
        /** @description The automation record. */
        public Communication_Automation__c automation { get; private set; }
        /** @description The processed where clause. */
        public String processedWhereClause { get; private set; }
        /** @description The final where clause. */
        public String finalWhereClause { get; private set; }
        /** @description The record query. */
        public String recordQuery { get; private set; }

        /**
         * @description Constructor for ValidationPreviewQuery
         * @param automation The automation record
         * @param processedWhereClause The processed where clause
         * @param finalWhereClause The final where clause
         * @param recordQuery The record query
         */
        public ValidationPreviewQuery(
            Communication_Automation__c automation,
            String processedWhereClause,
            String finalWhereClause,
            String recordQuery
        ) {
            this.automation = automation;
            this.processedWhereClause = processedWhereClause;
            this.finalWhereClause = finalWhereClause;
            this.recordQuery = recordQuery;
        }
    }

    /**
     * @description Builds the shared validation preview query metadata used by multiple helpers.
     * @param targetObject Target object API name used for the automation.
     * @param whereClause Dynamic WHERE clause supplied by the builder (without WHERE).
     * @param targetAgencies Comma-separated agency identifiers to scope the automation.
     * @param targetProducers Comma-separated producer identifiers for filtering.
     * @param ownerId Owner Id used for default producer scoping.
     * @param previewLimit Maximum number of preview records to fetch (defaults to 1000).
     * @return ValidationPreviewQuery containing automation context and SOQL query.
     */
    public static ValidationPreviewQuery buildValidationPreviewQuery(
        String targetObject,
        String whereClause,
        String targetAgencies,
        String targetProducers,
        Id ownerId,
        Integer previewLimit
    ) {
        Logger.info('=== VALIDATION PREVIEW CONTEXT START ===');
        Logger.info('targetObject: ' + targetObject);
        Logger.info('whereClause: ' + whereClause);
        Logger.info('targetAgencies: ' + targetAgencies);
        Logger.info('targetProducers: ' + targetProducers);
        Logger.info('ownerId: ' + ownerId);

        String processedWhereClause = String.isNotBlank(whereClause)
            ? RI_CommunicationAutomationUtils.processDynamicDates(whereClause)
            : whereClause;
        Logger.info('Processed where clause (after dynamic dates): ' + processedWhereClause);

        Communication_Automation__c mockAutomation = new Communication_Automation__c(
            Target_Object__c = targetObject,
            Target_Agencies__c = targetAgencies,
            Target_Producers__c = targetProducers,
            OwnerId = ownerId
        );

        processedWhereClause = RI_CommAutomationEligibilityHelper.applyAgencyProducerFilters(
            processedWhereClause,
            mockAutomation
        );
        Logger.info('Where clause after agency/producer filters: ' + processedWhereClause);

        // Apply communication flags so validation preview matches what will actually run
        // (Automated_Insured_Communication__c, Related_Branch__r.Insured_Communication__c, CCV_Policy__c, etc.)
        String finalWhereClause = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(
            processedWhereClause,
            targetObject
        );
        Logger.info('Final Where Clause for validation (with communication flags): ' + finalWhereClause);

        String countQuery = 'SELECT COUNT() FROM ' + targetObject;
        List<String> whereConditions = new List<String>();

        if (String.isNotBlank(finalWhereClause)) {
            whereConditions.add('(' + finalWhereClause + ')');
        }

        if (!whereConditions.isEmpty()) {
            countQuery += ' WHERE ' + String.join(whereConditions, ' AND ');
        }

        String selectFields = 'Id';
        if (targetObject == 'VRNA__Policy__c') {
            selectFields += ', VRNA__House__c, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, VRNA__Agency__c';
        } else if (targetObject == 'Account') {
            selectFields += ', VRNA__Primary_Producer__c, Agency__c';
        } else if (targetObject == 'VRNA__Change_Request_Endorsement__c') {
            selectFields += ', VRNA__Policy__c';
        }

        Integer limitSize = (previewLimit != null && previewLimit > 0) ? previewLimit : 1000;
        String recordQuery = countQuery.replace('COUNT()', selectFields) + ' LIMIT ' + limitSize;
        Logger.info('Validation record list SOQL (minimal fields): ' + recordQuery);

        return new ValidationPreviewQuery(mockAutomation, processedWhereClause, finalWhereClause, recordQuery);
    }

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

            ValidationPreviewQuery queryPlan = buildValidationPreviewQuery(
                targetObject,
                whereClause,
                targetAgencies,
                targetProducers,
                ownerId,
                1000
            );

            List<sObject> records = Database.query(queryPlan.recordQuery);

            // For validation previews, skip producer-eligibility filtering as well.
            // We want to see all records matching the base condition + targeting,
            // regardless of Automated_Insured_Communication__c, Related_Branch flags, etc.
            Boolean skipProducerFilter = true;
            List<sObject> filteredRecords = RI_CommAutomationRecordFilterUtil.applyFilters(
                queryPlan.automation,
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
            '(SELECT Id FROM Task_Automations__r), ' +
            'Job_Id__c ' +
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
