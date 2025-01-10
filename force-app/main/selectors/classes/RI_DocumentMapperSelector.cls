/**
 * @description       : Helper for getting Document_Mapper__c records
 * @author            : Ranjan
 * @last modified on  : 01-10-2025
 **/

@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_DocumentMapperSelector {
	@TestVisible
	static List<Document_Mapper__c> mockedData;
	static List<String> fieldList = new List<String>{ 'Id', 'Name', 'VDocs_GenCode__c', 'Description__c' };

	/**
	 * Get records by record Id
	 */
	public static Document_Mapper__c getById(Id recordId) {
		String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Document_Mapper__c';
		query += ' WHERE Id = \'' + recordId + '\' LIMIT 1';
		return queryData(query).get(0);
	}

	/**
	 * Get records by sObject type
	 */
	public static List<Document_Mapper__c> getBySObjectType(String sObjectType) {
		String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Document_Mapper__c';
		query += ' WHERE Applicable_sObject_Type__c INCLUDES (\'' + sObjectType + '\')';
		return queryData(query);
	}

	/**
	 * Get records by department type and policy coverage type
	 */
	public static List<Document_Mapper__c> getByDepartmentTypePolicyType(
		String sObjectType,
		String departmentType,
		String policyType
	) {
		// Base query with parameters for dynamic binding
		String baseQuery = 'SELECT ' + String.join(fieldList, ',') + ' FROM Document_Mapper__c WHERE ';

		if (sObjectType != null && departmentType != null && policyType != null) {
			String initialCondition = 'Applicable_sObject_Type__c INCLUDES (\'' + sObjectType + '\')';

			// Condition for Department Type and Policy Type
			List<String> subConditions = new List<String>();
			subConditions.add('Applicable_Department_Type__c INCLUDES (\'' + departmentType + '\')');
			subConditions.add('Applicable_Policy_Type__c INCLUDES (\'' + policyType + '\')');

			// Add condition for Is_Applicable_For_All_Types__c = true
			String finalCondition =
				'((' +
				String.join(subConditions, ' AND ') +
				') OR Is_Applicable_For_All_Types__c = true)';

			// Append all conditions to the base query
			baseQuery += initialCondition + ' AND ' + finalCondition + 'ORDER BY Name ASC';

			// Execute query with dynamic binding
			return queryData(baseQuery);
		} else {
			return new List<Document_Mapper__c>(); // Return empty list if any criteria is missing
		}
	}

	/**
	 * Query data (mockable for testing)
	 */
	static List<Document_Mapper__c> queryData(String query) {
		if (Test.isRunningTest() && mockedData != null) {
			return mockedData;
		}
		return Database.query(query);
	}
}
