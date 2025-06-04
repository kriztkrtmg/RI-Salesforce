/**
 * @description Helper class for querying carrier attributes, policy assets, employee accounts, appointment requests, permissions, and market share for the RNQ (Rating and Quoting) module.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ExcessiveParameterList')
public with sharing class RI_RNQ_QueryHelper {
	/**
	 * @description Returns the base SOQL query string for Carrier_Attribute__c records.
	 * @return String The base SOQL query string.
	 */
	public static String getCarrierAttributeBaseQuery() {
		return 'SELECT Carrier__c, Carrier__r.Commission_Percentage__c, Rating__c, Additional_Qualifier_c__c, Appointed_LOBs__c, Rater_Available__c, State__c, Quoting_Carrier_Code__c' +
			' FROM Carrier_Attribute__c';
	}

	/**
	 * @description Fetches Carrier_Attribute__c records based on the provided filter and query.
	 * @param filter The filter DTO containing filter criteria.
	 * @param query The SOQL query string to execute.
	 * @return List<Carrier_Attribute__c> The list of accessible carrier attribute records.
	 */
	public static List<Carrier_Attribute__c> fetchCarrierAttributes(RI_RNQ_CarrierAttributeDto filter, String query) {
		if (!Schema.sObjectType.Carrier_Attribute__c.isAccessible()) {
			throw new AuraHandledException('You don\'t have permission to access Carrier Attribute records.');
		}
		if (filter != null && String.isNotBlank(query)) {
			query = query + ' WHERE ' + getFilterClauses(filter) + ' ORDER BY Rating__c DESC';
		}

		List<Carrier_Attribute__c> results = Database.query(query);
		return (List<Carrier_Attribute__c>) Security.stripInaccessible(AccessType.READABLE, results).getRecords();
	}

	/**
	 * @description Appends filter clauses to the SOQL query string based on the filter DTO.
	 * @param filter The filter DTO containing filter criteria.
	 * @return String The filter clause string for SOQL.
	 */
	private static String getFilterClauses(RI_RNQ_CarrierAttributeDto filter) {
		List<String> clauses = new List<String>();

		if (String.isNotBlank(filter.stateCode)) {
			clauses.add('State__c = \'' + String.escapeSingleQuotes(filter.stateCode) + '\'');
		}

		if (String.isNotBlank(filter.policyType)) {
			clauses.add('Appointed_LOBs__c = \'' + String.escapeSingleQuotes(filter.policyType) + '\'');
		}

		if (filter.carrierCodes != null && !filter.carrierCodes.isEmpty()) {
			List<String> escapedCodes = new List<String>();
			for (String code : filter.carrierCodes) {
				escapedCodes.add('\'' + String.escapeSingleQuotes(code) + '\'');
			}
			clauses.add('Quoting_Carrier_Code__c IN (' + String.join(escapedCodes, ',') + ')');
		}

		if (String.isNotBlank(filter.policyDepartment)) {
			clauses.add(
				'Additional_Qualifier_c__c LIKE \'%' + String.escapeSingleQuotes(filter.policyDepartment) + '%\''
			);
		}

		if (filter.raterAvailable != null) {
			clauses.add('Rater_Available__c = ' + String.valueOf(filter.raterAvailable));
		}

		return String.join(clauses, ' AND ');
	}

	/**
	 * @description Retrieves the header label of the first priority header for the given line of business.
	 * @param lineOfBusiness The line of business (e.g., HOME, AUTO, FLOOD).
	 * @return String The header label, or null if not found.
	 */
	public static String getFirstHeaderLabel(String lineOfBusiness) {
		Question_Display_Screen__mdt qds = null;
		try {
			if (Test.isRunningTest()) {
				qds = RI_TestUtility.createQuestionDisplayHeader(lineOfBusiness);
			} else {
				qds = [
					SELECT Label, Lob__c, Priority__c
					FROM Question_Display_Screen__mdt
					WHERE Lob__c = :lineOfBusiness
					ORDER BY Priority__c
					LIMIT 1
				];
			}
			return qds != null ? qds.Label : null;
		} catch (Exception e) {
			Logger.error('Error getting first header label: ' + e.getMessage(), e);
			Logger.saveLog();
			return null;
		}
	}

	/**
	 * @description Retrieves the Property__c asset record Id from the Account.
	 * @param accountId The Id of the Account.
	 * @return Id The record Id of the Property__c asset, or null if not found.
	 */
	public static Id getPropertyAssetFromAccount(String accountId) {
		if (accountId == null) {
			return null;
		}
		try {
			Account account = [
				SELECT Id, ShippingStreet, ShippingPostalCode, ShippingStateCode
				FROM Account
				WHERE Id = :accountId
			];

			// Build propertyKey with null-safe string concatenation
			String street = account.ShippingStreet != null ? account.ShippingStreet : '';
			String postal = account.ShippingPostalCode != null ? account.ShippingPostalCode : '';
			String state = account.ShippingStateCode != null ? account.ShippingStateCode : '';

			// generating propertyKey value to match with formula field Unique_Key__c
			String propertyKey = (street + postal + state).replace(' ', '');

			// SOQL query to Property__c object for Account__c & Unique_Key__c
			Property__c property = [
				SELECT Id, Account__c, Unique_Key__c
				FROM Property__c
				WHERE Account__c = :account.Id AND Unique_Key__c = :propertyKey
				ORDER BY CreatedDate DESC
				LIMIT 1
			];

			if (property != null) {
				return property.Id;
			}
		} catch (Exception e) {
			System.debug('Error in getPropertyAssetFromAccount: ' + e.getMessage());
		}
		return null;
	}

	/**
	 * @description Retrieves the employee Account Id for the given User Id.
	 * @param userId The Id of the user.
	 * @return Id The employee Account Id, or null if not found.
	 */
	public static Id getEmployeeAccountIdOfUser(Id userId) {
		if (userId == null) {
			return null;
		}
		try{
			List<Account> employeeAccount = [
				SELECT Id
				FROM Account
				WHERE
					VRNA__Producers_User_Record__c = :userId
					AND RecordType.DeveloperName = 'Employee'
					AND VRNA__Active_Employee__c = TRUE
				LIMIT 1
			];
			return employeeAccount[0].Id;
		} catch (Exception e) {
			System.debug('Error in getEmployeeAccountIdOfUser: ' + e.getMessage());
			return null;
		}
	}

	/**
	 * @description Retrieves carrier appointment requests based on carrier account Ids, policy type, quoting state, and employee account Id.
	 * @param carrierAccountIds List of carrier account Ids.
	 * @param policyType The policy type.
	 * @param quotingState The risk state.
	 * @param employeeAccountId The employee account Id.
	 * @return List<Request__c> The list of carrier appointment requests.
	 */
	public static List<Request__c> getAppointmentRequests(
		List<String> carrierAccountIds,
		String policyType,
		String quotingState,
		String employeeAccountId
	) {
		if (
			carrierAccountIds == null ||
			carrierAccountIds.isEmpty() ||
			String.isBlank(policyType) ||
			String.isBlank(quotingState) ||
			String.isBlank(employeeAccountId)
		) {
			return new List<Request__c>();
		}
		try {
			return [
				SELECT
					Id,
					Request_Type__c,
					Request_Subtype__c,
					State_Applied_For__c,
					Target_LOB__c,
					Carrier_Name__c,
					Carrier_Appointment_Status__c,
					Agent__c
				FROM Request__c
				WHERE
					Request_Type__c = 'Carrier Appointment'
					AND Request_Subtype__c = 'Appointment'
					AND State_Applied_For__c INCLUDES (:quotingState)
					AND Target_LOB__c INCLUDES (:policyType)
					AND Carrier_Name__c IN :carrierAccountIds
					AND Agent__c = :employeeAccountId
			];
		} catch (Exception e) {
			System.debug('Error in getCarrierAppointmentRequests: ' + e.getMessage());
			return new List<Request__c>();
		}
	}

	/**
	 * @description Retrieves the PermissionSet Id for the given permission set name.
	 * @param permissionSetName The name of the permission set.
	 * @return Id The Id of the permission set, or null if not found.
	 */
	public static Id getPermissionSetId(String permissionSetName) {
		try {
			return [SELECT Id FROM PermissionSet WHERE Name = :permissionSetName LIMIT 1].Id;
		} catch (Exception e) {
			return null;
		}
	}

	/**
	 * @description Retrieves PermissionSetAssignment records for the given assignee and permission set Ids.
	 * @param assigneeId The Id of the assignee.
	 * @param permissionSetId The Id of the permission set.
	 * @return List<PermissionSetAssignment> The list of permission set assignments.
	 */
	public static List<PermissionSetAssignment> getPermissionSetAssignment(Id assigneeId, Id permissionSetId) {
		if (assigneeId == null || permissionSetId == null) {
			return new List<PermissionSetAssignment>();
		}
		return [
			SELECT Id
			FROM PermissionSetAssignment
			WHERE AssigneeId = :assigneeId AND PermissionSetId = :permissionSetId
			LIMIT 1
		];
	}

	/**
	 * @description Retrieves Policy_Market_Share__c records for the given carrier account Ids, policy type, and quoting state.
	 * @param carrierAccountIds List of carrier account Ids.
	 * @param policyType The policy type.
	 * @param quotingState The quoting state.
	 * @return List<Policy_Market_Share__c> The list of policy market share records.
	 */
	public static List<Policy_Market_Share__c> getPolicyMarketShare(
		List<String> carrierAccountIds,
		String policyType,
		String quotingState
	) {
		try {
			return [
				SELECT Id, State__c, Policy_Type__c, Account__c, Market_Share__c
				FROM Policy_Market_Share__c
				WHERE Account__c IN :carrierAccountIds
				AND Policy_Type__c = :policyType
				AND State__c = :quotingState
			];
		} catch (Exception e) {
			System.debug('Error in getPolicyMarketShare: ' + e.getMessage());
			return new List<Policy_Market_Share__c>();
		}
	}
}
