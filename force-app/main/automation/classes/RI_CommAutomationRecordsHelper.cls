/**
 * @description Helper class for Communication Automation records operations
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.NcssMethodCount')
public with sharing class RI_CommAutomationRecordsHelper {
    /**
     * @description Returns up to maxRecords records for the given automation using its target object and where clause
     * @param automationId The automation ID
     * @param maxRecords Optional max number of records to return (defaults to 200)
     * @return List<RI_CommAutomationWrapperHelper.AutomationListRecord> List of automation records
     */
    public static List<RI_CommAutomationWrapperHelper.AutomationListRecord> getAutomationRecords(
        String automationId,
        Integer maxRecords
    ) {
        try {
            if (String.isBlank(automationId)) {
                Logger.warn('getAutomationRecords: automationId is blank, returning empty list');
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            if (!Schema.sObjectType.Communication_Automation__c.isAccessible()) {
                Logger.warn(
                    'getAutomationRecords: Communication_Automation__c is not accessible, returning empty list'
                );
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            Integer limitSize = calculateLimitSize(maxRecords);
            Communication_Automation__c automation = loadAutomation(automationId);

            if (automation == null) {
                Logger.warn(
                    'getAutomationRecords: No automation found for ID: ' + automationId + ', returning empty list'
                );
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            String targetObject = automation.Target_Object__c;

            if (String.isBlank(targetObject)) {
                Logger.warn(
                    'getAutomationRecords: Target object is blank for automation: ' +
                        automationId +
                        ', returning empty list'
                );
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            // Use the same query building logic as record count to ensure consistency
            // This ensures we get the exact same records that the count shows
            List<SObject> baseRecords = RI_CommunicationAutomationDataHelper.buildRecordsQueryForAutomation(automation);

            Logger.info('Base records found (same as count query): ' + baseRecords.size());

            // Determine if producer filtering should be bypassed (admin-owned automation)
            Boolean skipProducerFilter = false;
            if (automation != null && automation.Owner != null && automation.Owner.Profile != null) {
                skipProducerFilter = automation.Owner.Profile.Name == 'System Administrator';
            }

            // Now filter these records the same way as record count
            // Filter out records that should be skipped
            Date currentExecutionDate = Date.today();
            List<sObject> filteredRecords = RI_SkippedAutomationHandler.filterSkippedRecordsOptimized(
                automation.Id,
                baseRecords,
                currentExecutionDate
            );

            Logger.info('Records found after skipped filter: ' + filteredRecords.size());

            List<sObject> producerFilteredRecords;
            if (skipProducerFilter) {
                producerFilteredRecords = filteredRecords;
            } else {
                // Apply producer eligibility filtering (same as scheduler)
                producerFilteredRecords = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
                    filteredRecords,
                    targetObject
                );
            }
            Logger.info('Records found after producer eligibility filter: ' + producerFilteredRecords.size());

            Boolean bypassUserFilter = false;
            if (automation != null) {
                if (RI_CommAutomationUserPermissions.isSystemAdministrator()) {
                    bypassUserFilter = true;
                } else if (automation.Owner != null && automation.Owner.Profile != null) {
                    bypassUserFilter = automation.Owner.Profile.Name == 'System Administrator';
                }
            }

            if (bypassUserFilter) {
                RI_CommAutomationUserFilterHelper.setBypassForCurrentContext(true);
            }
            List<sObject> userFilteredRecords;
            try {
                userFilteredRecords = bypassUserFilter
                    ? producerFilteredRecords
                    : RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
                          producerFilteredRecords,
                          automation
                      );
            } finally {
                if (bypassUserFilter) {
                    RI_CommAutomationUserFilterHelper.setBypassForCurrentContext(false);
                }
            }
            Logger.info('Records found after user activation filter: ' + userFilteredRecords.size());

            // Now we need to query these records again with full fields for display
            // Extract IDs from filtered records
            Set<Id> recordIds = new Set<Id>();
            for (sObject record : userFilteredRecords) {
                recordIds.add(record.Id);
            }

            if (recordIds.isEmpty()) {
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            // Query records with full fields for display, using the same IDs
            SchemaInfo schemaInfo = buildSchemaInfo(targetObject);
            if (schemaInfo == null) {
                Logger.warn(
                    'getAutomationRecords: Could not build schema info for target object: ' +
                        targetObject +
                        ', returning empty list'
                );
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            String selectFields = buildSelectFields(schemaInfo, targetObject);

            // Build ID list string for SOQL IN clause
            List<String> idStrings = new List<String>();
            for (Id recordId : recordIds) {
                idStrings.add('\'' + String.escapeSingleQuotes(String.valueOf(recordId)) + '\'');
            }
            String idList = String.join(idStrings, ',');

            String soql =
                'SELECT ' +
                selectFields +
                ' FROM ' +
                targetObject +
                ' WHERE Id IN (' +
                idList +
                ') LIMIT ' +
                limitSize;

            Logger.info('SOQL Query for record list: ' + soql);

            List<sObject> records = Database.query(soql);
            Logger.info('Records queried with full fields: ' + records.size());

            // Records are already filtered (skipped, producer eligibility, user activation)
            // Just need to convert to display format
            return buildAutomationRecords(records, targetObject, schemaInfo);
        } catch (Exception e) {
            Logger.error('Error getting automation records: ' + e.getMessage(), e);
            return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
        }
    }

    /**
     * @description Returns up to maxRecords records for the given target object and where clause (for condition validation)
     * @param targetObject The target object API name (e.g., VRNA__Policy__c)
     * @param whereClause The where clause to filter records (without the WHERE keyword)
     * @param maxRecords Optional max number of records to return (defaults to 200)
     * @param targetAgencies Comma-separated agency names for filtering
     * @param targetProducers Comma-separated producer IDs for filtering
     * @param ownerId Owner ID for default producer filtering
     * @return List<RI_CommAutomationWrapperHelper.AutomationListRecord> List of matching records
     */
    public static List<RI_CommAutomationWrapperHelper.AutomationListRecord> getAutomationRecords(
        String targetObject,
        String whereClause,
        Integer maxRecords,
        String targetAgencies,
        String targetProducers,
        Id ownerId
    ) {
        try {
            if (String.isBlank(targetObject)) {
                Logger.warn('getAutomationRecords: targetObject is blank, returning empty list');
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            Integer limitSize = calculateLimitSize(maxRecords);

            Logger.info('=== VALIDATION RECORD LIST START ===');
            Logger.info('targetObject: ' + targetObject);
            Logger.info('whereClause: ' + whereClause);
            Logger.info('targetAgencies: ' + targetAgencies);
            Logger.info('targetProducers: ' + targetProducers);
            Logger.info('ownerId: ' + ownerId);
            Logger.info('maxRecords: ' + maxRecords);

            // Use the exact same query logic as validation count to ensure consistency
            // Process dynamic dates first
            String processedWhereClause = processWhereClause(whereClause);
            Logger.info('Processed where clause (after dynamic dates): ' + processedWhereClause);

            // Apply agency/producer filters (same as validation count)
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

            // Append communication flags (same as validation count)
            String finalWhereClause = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(
                processedWhereClause,
                targetObject
            );
            Logger.info('Final Where Clause for validation record list: ' + finalWhereClause);

            // Build the same query as validation count (with minimal fields)
            String countQuery = 'SELECT COUNT() FROM ' + targetObject;
            List<String> whereConditions = new List<String>();

            if (String.isNotBlank(finalWhereClause)) {
                whereConditions.add('(' + finalWhereClause + ')');
            }

            if (!whereConditions.isEmpty()) {
                countQuery += ' WHERE ' + String.join(whereConditions, ' AND ');
            }

            // Use the same minimal field selection as validation count
            String selectFields = 'Id';
            if (targetObject == 'VRNA__Policy__c') {
                selectFields += ', VRNA__House__c, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, VRNA__Agency__c';
            } else if (targetObject == 'Account') {
                selectFields += ', VRNA__Primary_Producer__c, Agency__c';
            }

            // Query records with minimal fields (same as validation count - limit to 1000)
            String recordQuery = countQuery.replace('COUNT()', selectFields) + ' LIMIT 1000';
            Logger.info('Validation record list SOQL (minimal fields): ' + recordQuery);
            List<sObject> records = Database.query(recordQuery);
            Logger.info('Records found before producer eligibility filter: ' + records.size());

            Boolean skipProducerFilter = RI_CommAutomationUserPermissions.isSystemAdministrator();
            if (!skipProducerFilter && ownerId != null) {
                skipProducerFilter = true; // validation uses mock automation; treat admin owner same as current admin
            }

            List<sObject> producerFilteredRecords;
            if (skipProducerFilter) {
                producerFilteredRecords = records;
            } else {
                producerFilteredRecords = RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility(
                    records,
                    targetObject
                );
            }

            Boolean bypassUserFilter = RI_CommAutomationUserPermissions.isSystemAdministrator();
            if (bypassUserFilter) {
                RI_CommAutomationUserFilterHelper.setBypassForCurrentContext(true);
            }

            // Now query these filtered records with full fields for display
            if (producerFilteredRecords.isEmpty()) {
                if (bypassUserFilter) {
                    RI_CommAutomationUserFilterHelper.setBypassForCurrentContext(false);
                }
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            // Extract IDs from filtered records
            Set<Id> recordIds = new Set<Id>();
            for (sObject record : producerFilteredRecords) {
                recordIds.add(record.Id);
            }

            // Query records with full fields for display
            SchemaInfo schemaInfo = buildSchemaInfo(targetObject);
            if (schemaInfo == null) {
                Logger.warn(
                    'getAutomationRecords: Could not build schema info for target object: ' +
                        targetObject +
                        ', returning empty list'
                );
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            String fullSelectFields = buildSelectFields(schemaInfo, targetObject);

            // Build ID list string for SOQL IN clause
            List<String> idStrings = new List<String>();
            for (Id recordId : recordIds) {
                idStrings.add('\'' + String.escapeSingleQuotes(String.valueOf(recordId)) + '\'');
            }
            String idList = String.join(idStrings, ',');

            String fullRecordQuery =
                'SELECT ' +
                fullSelectFields +
                ' FROM ' +
                targetObject +
                ' WHERE Id IN (' +
                idList +
                ') LIMIT ' +
                limitSize;
            Logger.info('Validation record list SOQL (full fields): ' + fullRecordQuery);

            List<sObject> fullRecords = Database.query(fullRecordQuery);
            Logger.info('Records queried with full fields: ' + fullRecords.size());

            Logger.info('Validation record list returning ' + fullRecords.size() + ' records');
            Logger.saveLog();

            if (bypassUserFilter) {
                RI_CommAutomationUserFilterHelper.setBypassForCurrentContext(false);
            }

            return buildAutomationRecords(fullRecords, targetObject, schemaInfo);
        } catch (Exception e) {
            Logger.error('Error getting automation records by condition: ' + e.getMessage(), e);
            Logger.saveLog();
            return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
        }
    }

    /**
     * @description Calculates the limit size for the query
     * @param maxRecords The requested max records
     * @return Integer The calculated limit size
     */
    private static Integer calculateLimitSize(Integer maxRecords) {
        return (maxRecords == null || maxRecords <= 0 || maxRecords > 1000) ? 200 : maxRecords;
    }

    /**
     * @description Loads the automation record
     * @param automationId The automation ID
     * @return Communication_Automation__c The automation record
     */
    private static Communication_Automation__c loadAutomation(String automationId) {
        try {
            return [
                SELECT
                    Id,
                    Name,
                    Target_Object__c,
                    Where_Clause__c,
                    Type__c,
                    Owner.Profile.Name,
                    Target_Agencies__c,
                    Target_Producers__c,
                    OwnerId
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];
        } catch (Exception e) {
            Logger.warn(
                'loadAutomation: Could not load automation with ID: ' + automationId + ', error: ' + e.getMessage()
            );
            return null;
        }
    }

    /**
     * @description Builds schema information for the target object
     * @param targetObject The target object API name
     * @return SchemaInfo The schema information
     */
    @SuppressWarnings('PMD.EagerlyLoadedDescribeSObjectResult')
    private static SchemaInfo buildSchemaInfo(String targetObject) {
        try {
            Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(targetObject);
            if (sObjectType == null) {
                Logger.warn('buildSchemaInfo: Unknown target object: ' + targetObject);
                return null;
            }

            Schema.DescribeSObjectResult describe = sObjectType.getDescribe();
            Map<String, Schema.SObjectField> fieldsMap = describe.fields.getMap();

            return new SchemaInfo(fieldsMap.containsKey('Name'), fieldsMap.containsKey('Subject'));
        } catch (Exception e) {
            Logger.warn(
                'buildSchemaInfo: Error building schema info for target object: ' +
                    targetObject +
                    ', error: ' +
                    e.getMessage()
            );
            return null;
        }
    }

    /**
     * @description Builds the select fields for the SOQL query using dynamic field extraction
     * @param schemaInfo The schema information
     * @param targetObject The target object API name
     * @return String The select fields string
     */
    private static String buildSelectFields(SchemaInfo schemaInfo, String targetObject) {
        // Use the centralized dynamic field extraction
        String dynamicFields = RI_CommAutomationDataBuilder.buildDynamicFieldList(targetObject);

        // Add relationship fields for Policy records that are commonly needed in automation records
        if (targetObject == 'VRNA__Policy__c') {
            List<String> additionalFields = new List<String>{
                'VRNA__Account__r.Name',
                'VRNA__Issuing_Carrier__r.Name',
                'VRNA__Primary_Producer__r.Name',
                'VRNA__Account_Manager__r.Name',
                // Ensure ID fields needed for producer filtering are included
                'VRNA__House__c',
                'VRNA__Account_Manager__c',
                'VRNA__Primary_Producer__c'
            };

            // Add fields that aren't already included
            for (String field : additionalFields) {
                if (!dynamicFields.contains(field)) {
                    dynamicFields += ', ' + field;
                }
            }
        }

        // Add relationship fields for Account records that are commonly needed in automation records
        if (targetObject == 'Account') {
            List<String> additionalFields = new List<String>{
                'VRNA__Primary_Producer__r.Name',
                'VRNA__Account_Manager__r.Name',
                'Owner.Name',
                // Ensure ID field needed for producer filtering is included
                'VRNA__Primary_Producer__c'
            };

            // Add fields that aren't already included
            for (String field : additionalFields) {
                if (!dynamicFields.contains(field)) {
                    dynamicFields += ', ' + field;
                }
            }

            // Debug: Log final field list for Account queries
            Logger.info('Account Query Fields: ' + dynamicFields);
        }

        return dynamicFields;
    }

    /**
     * @description Processes the where clause with dynamic date tokens
     * @param whereClause The original where clause
     * @return String The processed where clause
     */
    private static String processWhereClause(String whereClause) {
        if (String.isNotBlank(whereClause)) {
            return RI_CommunicationAutomationUtils.processDynamicDates(whereClause);
        }
        return whereClause;
    }

    /**
     * @description Builds the complete SOQL query
     * @param targetObject The target object
     * @param selectFields The select fields
     * @param whereClause The where clause
     * @param limitSize The limit size
     * @return String The complete SOQL query
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static String buildSOQL(String targetObject, String selectFields, String whereClause, Integer limitSize) {
        String soql = 'SELECT ' + selectFields + ' FROM ' + targetObject;

        List<String> conditions = new List<String>();

        if (String.isNotBlank(whereClause)) {
            conditions.add('(' + whereClause + ')');
        }

        // Append communication flags for relevant objects
        String communicationFlags = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(
            whereClause,
            targetObject
        );
        if (String.isNotBlank(communicationFlags) && communicationFlags != whereClause) {
            // If communication flags were added, replace the original where clause
            conditions.clear();
            conditions.add('(' + communicationFlags + ')');
        }

        if (!conditions.isEmpty()) {
            soql += ' WHERE ' + String.join(conditions, ' AND ');
        }

        soql += ' LIMIT ' + limitSize;

        return soql;
    }

    /**
     * @description Builds automation record wrappers from sObject records
     * @param records The sObject records
     * @param targetObject The target object
     * @param schemaInfo The schema information
     * @return List<RI_CommAutomationWrapperHelper.AutomationListRecord> The automation records
     */
    private static List<RI_CommAutomationWrapperHelper.AutomationListRecord> buildAutomationRecords(
        List<sObject> records,
        String targetObject,
        SchemaInfo schemaInfo
    ) {
        List<RI_CommAutomationWrapperHelper.AutomationListRecord> automationRecords = new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();

        for (sObject record : records) {
            String recordId = (String) record.get('Id');
            String recordName = (String) record.get('Name');
            String recordUrl = '/lightning/r/' + targetObject + '/' + recordId + '/view';

            Map<String, Object> additionalFields = new Map<String, Object>();

            // Populate additional fields based on target object type
            if (targetObject == 'VRNA__Policy__c') {
                additionalFields = RI_PolicyFieldExtractor.extractPolicyFields(record);
            } else if (targetObject == 'Account') {
                additionalFields = RI_AccountFieldExtractor.extractAccountFields(record);
            }

            automationRecords.add(
                new RI_CommAutomationWrapperHelper.AutomationListRecord(
                    recordId,
                    recordName,
                    recordUrl,
                    targetObject,
                    additionalFields
                )
            );
        }

        return automationRecords;
    }

    /**
     * @description Inner class to hold schema information
     * @author Binod Mishra
     */
    private class SchemaInfo {
        /** @description Whether the object has a Name field */
        public Boolean hasName;
        /** @description Whether the object has a Subject field */
        public Boolean hasSubject;

        /**
         * @description Constructor for SchemaInfo
         * @param hasName Whether the object has a Name field
         * @param hasSubject Whether the object has a Subject field
         */
        public SchemaInfo(Boolean hasName, Boolean hasSubject) {
            this.hasName = hasName;
            this.hasSubject = hasSubject;
        }
    }
}
