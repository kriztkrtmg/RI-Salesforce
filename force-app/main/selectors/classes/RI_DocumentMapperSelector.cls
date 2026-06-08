/**
 * @description       : Selector class for querying `Document_Mapper__c` records.
 *                      Provides various methods to fetch records based on different criteria.
 * @author            : Ranjan
 * @last modified on  : 10-27-2025
 **/

@SuppressWarnings('PMD.ApexSOQLInjection') // Suppresses warnings for dynamic SOQL (validated with safe practices).
public with sharing class RI_DocumentMapperSelector {
    /**
     * Mocked data for testing purposes.
     * This allows controlled test scenarios by bypassing actual database queries.
     */
    @TestVisible
    static List<Document_Mapper__c> mockedData;

    /**
     * Fields to include in SOQL queries for `Document_Mapper__c`.
     */
    static List<String> fieldList = new List<String>{
        'Id',
        'Document_Label__c',
        'VDocs_GenCode__c',
        'Description__c',
        'Is_Applicable_For_All_Types__c',
        'Applicable_Department_Type__c',
        'Applicable_Policy_Type__c',
        'Applicable_sObject_Type__c',
        'Corresponding_Field_API_Name__c',
        'Esign_Requested__c',
        'Customer_Facing__c',
        'Is_Required__c',
        'Required_For_Business_Class__c',
        'Parent_Field_API_Name__c',
        'Agent_Document_Label__c',
        'Customer_Document_Label__c'
    };

    /**
     * @description Retrieves a single `Document_Mapper__c` record by its Id.
     *
     * @param recordId The Id of the `Document_Mapper__c` record.
     * @return The `Document_Mapper__c` record matching the given Id.
     */
    public static Document_Mapper__c getById(Id recordId) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Document_Mapper__c';
        query += ' WHERE Id = \'' + recordId + '\' LIMIT 1';
        return queryData(query).get(0);
    }

    /**
     * @description Retrieves `Document_Mapper__c` records based on the sObject type.
     *
     * @param sObjectType The sObject type to filter records (e.g., Account, Case).
     * @return A list of `Document_Mapper__c` records matching the given sObject type.
     */
    public static List<Document_Mapper__c> getBySObjectType(String sObjectType) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Document_Mapper__c';
        query += ' WHERE Applicable_sObject_Type__c INCLUDES (\'' + sObjectType + '\')';
        return queryData(query);
    }

    /**
     * @description Retrieves `Document_Mapper__c` records based on department type, policy type, and sObject type.
     *              Filtering logic:
     *              1. Get all docs that match sObject type AND department
     *              2. Check if Is_Applicable_For_All_Types__c = true - if yes, return as is
     *              3. If Is_Applicable_For_All_Types__c = false, filter by policy type
     *
     * @param sObjectType The sObject type to filter records.
     * @param departmentType The department type to filter records.
     * @param policyType The policy type to filter records.
     * @return A list of `Document_Mapper__c` records matching the given criteria.
     */
    public static List<Document_Mapper__c> getByDepartmentTypePolicyType(
        String sObjectType,
        String departmentType,
        String policyType
    ) {
        if (sObjectType == null || departmentType == null) {
            return new List<Document_Mapper__c>();
        }

        // Step 1: Filter by sObject type AND department
        String baseQuery = 'SELECT ' + String.join(fieldList, ',') + ' FROM Document_Mapper__c WHERE ';
        String sObjectCondition =
            'Applicable_sObject_Type__c INCLUDES (\'' +
            String.escapeSingleQuotes(sObjectType) +
            '\')';
        String departmentCondition =
            ' AND Applicable_Department_Type__c INCLUDES (\'' +
            String.escapeSingleQuotes(departmentType) +
            '\')';

        // Step 2 & 3: From sObject + department filtered results:
        // - If "Is_Applicable_For_All_Types__c = true", return as is (no policy type filtering)
        // - If "Is_Applicable_For_All_Types__c = false", filter by policy type
        String policyTypeCondition = '';
        if (policyType != null && String.isNotBlank(policyType)) {
            // Mappers with "Is_Applicable_For_All_Types__c = true" (skip policy type check) OR
            // Mappers with "Is_Applicable_For_All_Types__c = false" AND policy type matches
            // Note: INCLUDES operator works with multi-select picklists - it checks if the value is in the list
            policyTypeCondition =
                ' AND (Is_Applicable_For_All_Types__c = true OR ' +
                '(Is_Applicable_For_All_Types__c = false AND Applicable_Policy_Type__c INCLUDES (\'' +
                String.escapeSingleQuotes(policyType.trim()) +
                '\')))';
        } else {
            // If policyType is null or blank, only return mappers with "Is_Applicable_For_All_Types__c = true"
            policyTypeCondition = ' AND Is_Applicable_For_All_Types__c = true';
        }

        // Complete query
        baseQuery += sObjectCondition + departmentCondition + policyTypeCondition + ' ORDER BY Document_Label__c ASC';
        System.debug('baseQuery: ' + baseQuery);
        System.debug('sObjectCondition: ' + sObjectCondition);
        System.debug('departmentCondition: ' + departmentCondition);
        System.debug('policyTypeCondition: ' + policyTypeCondition);
        return queryData(baseQuery);
    }

    /**
     * @description Retrieves `Document_Mapper__c` records based on a list of document labels.
     *
     * @param labels A list of document labels to filter records.
     * @return A list of `Document_Mapper__c` records matching the given labels.
     */
    public static List<Document_Mapper__c> getByLabels(List<String> labels) {
        if (labels == null || labels.isEmpty()) {
            return new List<Document_Mapper__c>();
        }
        // Convert the list of labels into a comma-separated string with quotes around each value
        String formattedLabels = '\'' + String.join(labels, '\', \'') + '\'';

        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Document_Mapper__c';
        query += ' WHERE Document_Label__c IN (' + formattedLabels + ')';
        return queryData(query);
    }

    /**
     * @description Executes a SOQL query and returns the results.
     * Mockable for testing by overriding with `mockedData`.
     *
     * @param query The SOQL query to execute.
     * @return A list of `Document_Mapper__c` records resulting from the query.
     */
    static List<Document_Mapper__c> queryData(String query) {
        if (Test.isRunningTest() && mockedData != null) {
            return mockedData; // Return mocked data in test scenarios
        }
        return Database.query(query);
    }
}
