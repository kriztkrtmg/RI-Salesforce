/**
 * @description Helper class for Communication Automation records operations
 * @author Binod Mishra
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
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
            validateInput(automationId);

            Integer limitSize = calculateLimitSize(maxRecords);
            Communication_Automation__c automation = loadAutomation(automationId);

            String targetObject = automation.Target_Object__c;
            String whereClause = automation.Where_Clause__c;

            if (String.isBlank(targetObject)) {
                return new List<RI_CommAutomationWrapperHelper.AutomationListRecord>();
            }

            SchemaInfo schemaInfo = buildSchemaInfo(targetObject);
            String selectFields = buildSelectFields(schemaInfo, targetObject);
            String processedWhereClause = processWhereClause(whereClause);
            String soql = buildSOQL(targetObject, selectFields, processedWhereClause, limitSize);

            List<sObject> records = Database.query(soql);

            // Filter out records that should be skipped based on Skipped_Automation__c records
            Date currentExecutionDate = Date.today();
            List<sObject> filteredRecords = RI_SkippedAutomationHandler.filterAlreadySkippedRecords(
                automation.Id,
                records,
                currentExecutionDate
            );

            return buildAutomationRecords(filteredRecords, targetObject, schemaInfo);
        } catch (Exception e) {
            Logger.error('Error getting automation records: ' + e.getMessage(), e);
            throw new AuraHandledException('Error getting automation records: ' + e.getMessage());
        }
    }

    /**
     * @description Returns up to maxRecords records for the given target object and where clause (for condition validation)
     * @param targetObject The target object API name (e.g., VRNA__Policy__c)
     * @param whereClause The where clause to filter records (without the WHERE keyword)
     * @param maxRecords Optional max number of records to return (defaults to 200)
     * @return List<RI_CommAutomationWrapperHelper.AutomationListRecord> List of matching records
     */
    public static List<RI_CommAutomationWrapperHelper.AutomationListRecord> getAutomationRecords(
        String targetObject,
        String whereClause,
        Integer maxRecords
    ) {
        try {
            if (String.isBlank(targetObject)) {
                throw new AuraHandledException('Target Object is required.');
            }

            Integer limitSize = calculateLimitSize(maxRecords);

            SchemaInfo schemaInfo = buildSchemaInfo(targetObject);
            String selectFields = buildSelectFields(schemaInfo, targetObject);
            String processedWhereClause = processWhereClause(whereClause);
            String soql = buildSOQL(targetObject, selectFields, processedWhereClause, limitSize);

            List<sObject> records = Database.query(soql);

            // For condition validation, we don't filter out skipped records
            // since we want to show all records that match the condition
            return buildAutomationRecords(records, targetObject, schemaInfo);
        } catch (Exception e) {
            Logger.error('Error getting automation records by condition: ' + e.getMessage(), e);
            throw new AuraHandledException('Error getting automation records by condition: ' + e.getMessage());
        }
    }

    /**
     * @description Validates input parameters
     * @param automationId The automation ID to validate
     */
    private static void validateInput(String automationId) {
        if (String.isBlank(automationId) || !Schema.sObjectType.Communication_Automation__c.isAccessible()) {
            throw new AuraHandledException('Automation ID is required.');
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
        return [
            SELECT Id, Name, Target_Object__c, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
            LIMIT 1
        ];
    }

    /**
     * @description Builds schema information for the target object
     * @param targetObject The target object API name
     * @return SchemaInfo The schema information
     */
    @SuppressWarnings('PMD.EagerlyLoadedDescribeSObjectResult')
    private static SchemaInfo buildSchemaInfo(String targetObject) {
        Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(targetObject);
        if (sObjectType == null) {
            throw new AuraHandledException('Unknown target object: ' + targetObject);
        }

        Schema.DescribeSObjectResult describe = sObjectType.getDescribe();
        Map<String, Schema.SObjectField> fieldsMap = describe.fields.getMap();

        return new SchemaInfo(fieldsMap.containsKey('Name'), fieldsMap.containsKey('Subject'));
    }

    /**
     * @description Builds the select fields for the SOQL query
     * @param schemaInfo The schema information
     * @param targetObject The target object API name
     * @return String The select fields string
     */
    private static String buildSelectFields(SchemaInfo schemaInfo, String targetObject) {
        List<String> fieldTokens = new List<String>{ 'Id' };

        if (schemaInfo.hasName) {
            fieldTokens.add('Name');
        } else if (schemaInfo.hasSubject) {
            fieldTokens.add('Subject');
        }

        // Add additional fields for VRNA__Policy__c records
        if (targetObject == 'VRNA__Policy__c') {
            fieldTokens.addAll(
                new List<String>{
                    'VRNA__Account__r.Name',
                    'VRNA__Policy_Number__c',
                    'VRNA__Effective_Date__c',
                    'VRNA__Cancellation_Date__c',
                    'VRNA__Status__c',
                    'VRNA__Policy_Issuing_State_picklist__c',
                    'VRNA__Initial_Premium_Amount__c',
                    'VRNA__Issuing_Carrier__r.Name',
                    'VRNA__Branch__c',
                    'VRNA__Primary_Producer__r.Name',
                    'VRNA__House__c',
                    'VRNA__Account_Manager__r.Name'
                }
            );
        }

        return String.join(fieldTokens, ', ');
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
            String recordName = extractRecordName(record, schemaInfo, recordId);
            String recordUrl = buildRecordUrl(targetObject, recordId);

            Map<String, Object> additionalFields = new Map<String, Object>();

            // Populate additional fields for VRNA__Policy__c records
            if (targetObject == 'VRNA__Policy__c') {
                additionalFields = extractPolicyFields(record);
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
     * @description Extracts the record name from the sObject
     * @param record The sObject record
     * @param schemaInfo The schema information
     * @param recordId The record ID as fallback
     * @return String The record name
     */
    private static String extractRecordName(sObject record, SchemaInfo schemaInfo, String recordId) {
        if (schemaInfo.hasName && record.get('Name') != null) {
            return (String) record.get('Name');
        } else if (schemaInfo.hasSubject && record.get('Subject') != null) {
            return (String) record.get('Subject');
        } else {
            return recordId;
        }
    }

    /**
     * @description Builds the record URL for Lightning
     * @param targetObject The target object
     * @param recordId The record ID
     * @return String The record URL
     */
    private static String buildRecordUrl(String targetObject, String recordId) {
        return '/lightning/r/' + targetObject + '/' + recordId + '/view';
    }

    /**
     * @description Extracts additional fields from VRNA__Policy__c records
     * @param record The VRNA__Policy__c record
     * @return Map<String, Object> Map of additional fields
     */
    private static Map<String, Object> extractPolicyFields(sObject record) {
        Map<String, Object> fields = new Map<String, Object>();

        try {
            // Account Name and URL
            if (record.getSObject('VRNA__Account__r') != null) {
                fields.put('AccountName', record.getSObject('VRNA__Account__r').get('Name'));
                String accountId = (String) record.get('VRNA__Account__c');
                fields.put('AccountId', accountId);
                fields.put('AccountUrl', '/lightning/r/Account/' + accountId + '/view');
            }

            // Policy fields
            fields.put('PolicyName', record.get('Name'));
            fields.put('PolicyNumber', record.get('VRNA__Policy_Number__c'));
            fields.put('EffectiveDate', record.get('VRNA__Effective_Date__c'));
            fields.put('CancellationDate', record.get('VRNA__Cancellation_Date__c'));
            fields.put('Status', record.get('VRNA__Status__c'));
            fields.put('PolicyIssuingState', record.get('VRNA__Policy_Issuing_State_picklist__c'));
            fields.put('InitialPremiumAmount', record.get('VRNA__Initial_Premium_Amount__c'));

            // Issuing Carrier (Company) Name and URL
            if (record.getSObject('VRNA__Issuing_Carrier__r') != null) {
                fields.put('IssuingCarrierName', record.getSObject('VRNA__Issuing_Carrier__r').get('Name'));
                String issuingCarrierId = (String) record.get('VRNA__Issuing_Carrier__c');
                fields.put('IssuingCarrierId', issuingCarrierId);
                fields.put('IssuingCarrierUrl', '/lightning/r/Account/' + issuingCarrierId + '/view');
            }

            fields.put('Branch', record.get('VRNA__Branch__c'));

            // Producer Name and URL
            if (record.getSObject('VRNA__Primary_Producer__r') != null) {
                fields.put('Producer', record.getSObject('VRNA__Primary_Producer__r').get('Name'));
                String producerId = (String) record.get('VRNA__Primary_Producer__c');
                fields.put('ProducerId', producerId);
                fields.put('ProducerUrl', '/lightning/r/Contact/' + producerId + '/view');
            }

            fields.put('House', record.get('VRNA__House__c'));

            // Account Manager Name and URL
            if (record.getSObject('VRNA__Account_Manager__r') != null) {
                fields.put('AccountManager', record.getSObject('VRNA__Account_Manager__r').get('Name'));
                String accountManagerId = (String) record.get('VRNA__Account_Manager__c');
                fields.put('AccountManagerId', accountManagerId);
                fields.put('AccountManagerUrl', '/lightning/r/Contact/' + accountManagerId + '/view');
            }
        } catch (Exception e) {
            Logger.error('Error extracting policy fields: ' + e.getMessage(), e);
        }

        return fields;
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
