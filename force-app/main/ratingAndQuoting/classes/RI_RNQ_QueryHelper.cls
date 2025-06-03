/**
 * Helper class for handling SOQL queries and data retrieval operations related to Rating and Quoting functionality.
 * This class provides methods for querying carrier attributes, property assets, employee accounts, and other related data.
 * All methods are static and handle data access with proper security checks.
 */
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ExcessiveParameterList')
public with sharing class RI_RNQ_QueryHelper {
    /**
     * Returns the base SOQL query string for Carrier Attribute records.
     * @description Builds and returns the base SOQL query for Carrier Attribute records with commonly used fields
     * @return String containing the base SOQL query with selected fields
     */
    public static String getCarrierAttributeBaseQuery() {
        return 'SELECT Carrier__c, Carrier__r.Commission_Percentage__c, Rating__c, Additional_Qualifier_c__c, Appointed_LOBs__c, Rater_Available__c, State__c, Quoting_Carrier_Code__c, Commission_Percent__c' +
            ' FROM Carrier_Attribute__c';
    }

    /**
     * Fetches Carrier Attribute records based on the provided filter criteria.
     * @description Retrieves filtered carrier attribute records with proper security checks and access validation
     * @param filter RI_RNQ_CarrierAttributeDto containing filter criteria
     * @param query Base SOQL query string
     * @return List<Carrier_Attribute__c> List of filtered carrier attributes
     * @throws AuraHandledException if user doesn't have access to Carrier Attribute records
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
     * Builds filter clauses for SOQL query based on the provided filter criteria.
     * @description Constructs WHERE clause conditions for carrier attribute queries based on filter parameters
     * @param filter RI_RNQ_CarrierAttributeDto containing filter criteria
     * @return String containing the WHERE clause conditions joined by AND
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
     * Retrieves header label of first priority header of related lineOfBusiness
     * @description Gets the label of the highest priority question display screen for a given line of business
     * @param lineOfBusiness - HOME/AUTO/FLOOD
     * @return string header label
     */
    public static String getFirstHeaderLabel(String lineOfBusiness) {
        Question_Display_Screen__mdt qds = null;
        try {
            if (Test.isRunningTest()) {
                qds = RI_TestUtility.createQuestionDisplayHeader(lineOfBusiness);
            } else {
                if (!Schema.sObjectType.Question_Display_Screen__mdt.isAccessible()) {
                    Logger.error('User does not have access to Question Display Screen metadata', null);
                    return null;
                }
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
     * Retrieves Property__c asset recordId from the Account
     * @description Finds the property asset record associated with an account based on shipping address
     * @param accountId - Record Id of account
     * @return recordId of Property__c asset for a Account if asset exists
     */
    public static Id getPropertyAssetFromAccount(String accountId) {
        if (accountId == null) {
            return null;
        }
        try {
            if (!Schema.sObjectType.Account.isAccessible() || !Schema.sObjectType.Property__c.isAccessible()) {
                Logger.error('User does not have access to Account or Property records', null);
                return null;
            }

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
            Logger.error('Error in getPropertyAssetFromAccount: ' + e.getMessage(), e);
            Logger.saveLog();
        }
        return null;
    }

    /**
     * Retrieves employee account Id of the user Id
     * @description Finds the employee account record associated with a given user ID
     * @param userId - Id of the user
     * @return Id of the employee account
     */
    public static Id getEmployeeAccountIdOfUser(Id userId) {
        if (userId == null) {
            return null;
        }
        try {
            if (!Schema.sObjectType.Account.isAccessible()) {
                Logger.error('User does not have access to Account records', null);
                return null;
            }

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
            Logger.error('Error in getEmployeeAccountIdOfUser: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
    }

    /**
     * Retrieves carrier appointment requests from the carrier account ids, policy type, risk state and employee account id
     * @description Gets appointment requests for specified carriers and parameters
     * @param carrierAccountIds - List of carrier account ids
     * @param policyType - Policy type
     * @param quotingState - Risk state
     * @param employeeAccountId - Id of the employee account
     * @return List of carrier appointment requests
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
            if (!Schema.sObjectType.Request__c.isAccessible()) {
                Logger.error('User does not have access to Request records', null);
                return new List<Request__c>();
            }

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
            Logger.error('Error in getCarrierAppointmentRequests: ' + e.getMessage(), e);
            Logger.saveLog();
            return new List<Request__c>();
        }
    }

    /**
     * Retrieves permission set Id from the permission set name
     * @description Gets the ID of a permission set by its name
     * @param permissionSetName - Name of the permission set
     * @return Id of the permission set
     */
    public static Id getPermissionSetId(String permissionSetName) {
        try {
            if (!Schema.sObjectType.PermissionSet.isAccessible()) {
                Logger.error('User does not have access to Permission Set records', null);
                return null;
            }
            return [SELECT Id FROM PermissionSet WHERE Name = :permissionSetName LIMIT 1].Id;
        } catch (Exception e) {
            Logger.error('Error in getPermissionSetId: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
    }

    /**
     * Retrieves permission set assignment from the assignee Id and permission set Id
     * @description Gets permission set assignments for a specific user and permission set
     * @param assigneeId - Id of the assignee
     * @param permissionSetId - Id of the permission set
     * @return List of permission set assignments
     */
    public static List<PermissionSetAssignment> getPermissionSetAssignment(Id assigneeId, Id permissionSetId) {
        if (assigneeId == null || permissionSetId == null) {
            return new List<PermissionSetAssignment>();
        }
        try {
            if (!Schema.sObjectType.PermissionSetAssignment.isAccessible()) {
                Logger.error('User does not have access to Permission Set Assignment records', null);
                return new List<PermissionSetAssignment>();
            }
            return [
                SELECT Id
                FROM PermissionSetAssignment
                WHERE AssigneeId = :assigneeId AND PermissionSetId = :permissionSetId
                LIMIT 1
            ];
        } catch (Exception e) {
            Logger.error('Error in getPermissionSetAssignment: ' + e.getMessage(), e);
            Logger.saveLog();
            return new List<PermissionSetAssignment>();
        }
    }

    /**
     * Retrieves policy market share records for specified carriers, policy type, and state.
     * @description Gets market share information for specified carriers and parameters
     * @param carrierAccountIds List of carrier account IDs
     * @param policyType Policy type
     * @param quotingState Risk state
     * @return List<Policy_Market_Share__c> List of matching policy market share records
     */
    public static List<Policy_Market_Share__c> getPolicyMarketShare(
        List<String> carrierAccountIds,
        String policyType,
        String quotingState
    ) {
        try {
            if (!Schema.sObjectType.Policy_Market_Share__c.isAccessible()) {
                Logger.error('User does not have access to Policy Market Share records', null);
                return new List<Policy_Market_Share__c>();
            }
            return [
                SELECT Id, State__c, Policy_Type__c, Account__c, Market_Share__c
                FROM Policy_Market_Share__c
                WHERE Account__c IN :carrierAccountIds AND Policy_Type__c = :policyType AND State__c = :quotingState
            ];
        } catch (Exception e) {
            Logger.error('Error in getPolicyMarketShare: ' + e.getMessage(), e);
            Logger.saveLog();
            return new List<Policy_Market_Share__c>();
        }
    }
}
