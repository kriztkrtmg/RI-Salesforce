/**
 * @description Helper class for rating and quoting related database queries and operations.
 * Contains utility methods for fetching carrier attributes, property assets, employee accounts,
 * appointment requests, permission sets, and policy market share data.
 */
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ExcessiveParameterList')
public with sharing class RI_RNQ_QueryHelper {
    /**
     * @description Returns the base SOQL query string for Carrier_Attribute__c object
     * @return String containing the base SELECT clause for carrier attributes
     */
    public static String getCarrierAttributeBaseQuery() {
        return 'SELECT Carrier__c, Carrier__r.Commission_Percentage__c, Rating__c, Additional_Qualifier_c__c, Appointed_LOBs__c, Rater_Available__c, State__c, Quoting_Carrier_Code__c, Commission_Percent__c, Promotions__c' +
            ' FROM Carrier_Attribute__c';
    }

    /**
     * @description Fetches carrier attributes based on provided filter criteria
     * @param filter DTO containing filter criteria for carrier attributes
     * @param query Base SOQL query string to execute
     * @return List of Carrier_Attribute__c records matching the filter criteria
     * @throws AuraHandledException if user lacks permission to access Carrier Attribute records
     */
    public static List<Carrier_Attribute__c> fetchCarrierAttributes(RI_RNQ_CarrierAttributeDto filter, String query) {
        if (filter != null && String.isNotBlank(query)) {
            query = query + ' WHERE ' + getFilterClauses(filter) + ' ORDER BY Rating__c DESC';
        }
        List<Carrier_Attribute__c> results = Database.query(query);
        return (List<Carrier_Attribute__c>) Security.stripInaccessible(AccessType.READABLE, results).getRecords();
    }

    // /**
    //  * @description Builds WHERE clause conditions based on filter criteria
    //  * @param filter DTO containing filter criteria to convert to SOQL conditions
    //  * @return String containing the WHERE clause conditions joined with AND
    //  */
    // // Appends Filter clauses in SOQL query string
    private static String getFilterClauses(RI_RNQ_CarrierAttributeDto filter) {
        List<String> clauses = new List<String>();

        RI_RNQUtils.addClauseForStateCode(filter.stateCode, clauses);
        RI_RNQUtils.addClauseForPolicyType(filter.policyType, clauses);
        RI_RNQUtils.addClauseForCarrierCodes(filter.carrierCodes, clauses);
        RI_RNQUtils.addClauseForPolicyDepartment(filter.policyDepartment, clauses);
        RI_RNQUtils.addClauseForRaterAvailability(filter.raterAvailable, clauses);

        return String.join(clauses, ' AND ');
    }

    /**
     * @description Retrives header label of first priority header of related lineOfBusiness
     * @param lineOfBusiness - HOME/AUTO/FLOOD
     * @return string header label
     * This method is needed to fill Last_Stage__c value of Quote_Request__c record.
     */
    public static String getFirstHeaderLabel(String lineOfBusiness) {
        Question_Display_Screen__mdt qds = null;
        try {
            if (Test.isRunningTest()) {
                qds = RI_TestUtility.createQuestionDisplayHeader(lineOfBusiness);
            } else {
                if (!Schema.sObjectType.Question_Display_Screen__mdt.isAccessible()) {
                    throw new SecurityException('Insufficient permissions to access Question Display Screen records');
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
     * @description Retrives Property__c asset recordId from the Account
     * @param accountId - Record Id of account
     * @return recordId of Property__c asset for a Account if asset exists
     */
    public static Id getPropertyAssetFromAccount(String accountId) {
        if (accountId == null) {
            return null;
        }
        try {
            if (!Schema.sObjectType.Account.isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Account records');
            }
            Account account = [
                SELECT Id, ShippingStreet, ShippingPostalCode, ShippingStateCode
                FROM Account
                WHERE Id = :accountId
            ];

            String propertyKey = RI_RNQUtils.constructPropertyKey(account);

            // SOQL query to Property__c object for Account__c & Unique_Key__c
            if (!Schema.sObjectType.Property__c.isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Property records');
            }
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
     * @description Retrives employee account Id of the user Id
     * @param userId - Id of the user
     * @return Id of the employee account
     */
    public static Id getEmployeeAccountIdOfUser(Id userId) {
        if (userId == null) {
            return null;
        }
        try {
            if (!Schema.sObjectType.Account.isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Account records');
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
     * @description Retrives carrier appointment requests from the carrier account ids, policy type, risk state and employee account id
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
        try {
            if (!Schema.sObjectType.Request__c.isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Request records');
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
     * @description Retrives permission set Id from the permission set name
     * @param permissionSetName - Name of the permission set
     * @return Id of the permission set
     */
    public static Id getPermissionSetId(String permissionSetName) {
        return RI_RNQUtils.getPermissionSetId(permissionSetName);
    }

    /**
     * @description Retrives permission set assignment from the assignee Id and permission set Id
     * @param assigneeId - Id of the assignee
     * @param permissionSetId - Id of the permission set
     * @return List of permission set assignments
     */
    public static List<PermissionSetAssignment> getPermissionSetAssignment(Id assigneeId, Id permissionSetId) {
        return RI_RNQUtils.getPermissionSetAssignment(assigneeId, permissionSetId);
    }

    /**
     * @description Retrieves policy market share data for specified carriers, policy type, and state
     * @param carrierAccountIds List of carrier account IDs to filter by
     * @param policyType Policy type to filter by (e.g., HOME, AUTO, FLOOD)
     * @param quotingState State code to filter by
     * @return List of Policy_Market_Share__c records matching the criteria
     */
    public static List<Policy_Market_Share__c> getPolicyMarketShare(
        List<String> carrierAccountIds,
        String policyType,
        String quotingState
    ) {
        try {
            if (!Schema.sObjectType.Policy_Market_Share__c.isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Policy Market Share records');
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
