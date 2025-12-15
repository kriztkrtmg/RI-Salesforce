/**
 * @description
 *   Service class for updating Policy ownership and related fields (Owner, Producer, Branch, Agency, Account Manager)
 *   from the claiming user's Employee Account. This class is reusable across all claim operations.
 */
public without sharing class RI_LeadBankPolicyOwnershipService {
    /**
     * @description Updates Policy ownership and related fields from user's Employee Account
     * @param policyId Policy ID to update
     * @param userId User ID who is claiming the policy
     */
    public static void updatePolicyOwnershipFromEmployeeAccount(Id policyId, Id userId) {
        validatePermissions();

        // Get Policy to check Department
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Policy records.');
        }

        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        EmployeeAccountInfo empInfo = getEmployeeAccountInfo(userId, policy.VRNA__Department__c);

        if (empInfo == null) {
            throw new AuraHandledException(
                'Unable to claim lead: Employee Account not found. Please contact your administrator to set up your Employee Account.'
            );
        }

        // Update Policy fields from Employee Account
        updatePolicyFieldsFromEmployeeAccount(policy, userId, empInfo);

        update policy;
    }

    /**
     * @description Updates Policy ownership and related fields from user's Employee Account
     * @param policy Policy record to update (must have Id and VRNA__Department__c set)
     * @param userId User ID who is claiming the policy
     */
    public static void updatePolicyOwnershipFromEmployeeAccount(VRNA__Policy__c policy, Id userId) {
        validatePermissions();

        EmployeeAccountInfo empInfo = getEmployeeAccountInfo(userId, policy.VRNA__Department__c);

        if (empInfo == null) {
            throw new AuraHandledException(
                'Unable to claim lead: Employee Account not found. Please contact your administrator to set up your Employee Account.'
            );
        }

        // Update Policy fields from Employee Account
        updatePolicyFieldsFromEmployeeAccount(policy, userId, empInfo);

        update policy;
    }

    /**
     * @description Updates Policy fields (Owner, Producer, Branch, Agency, Account Manager) from Employee Account
     * @param policy Policy record to update
     * @param userId User ID who is claiming the policy
     * @param empInfo Employee Account information
     */
    private static void updatePolicyFieldsFromEmployeeAccount(
        VRNA__Policy__c policy,
        Id userId,
        EmployeeAccountInfo empInfo
    ) {
        // Update Owner with FLS check
        if (Schema.sObjectType.VRNA__Policy__c.fields.OwnerId.isUpdateable()) {
            policy.OwnerId = userId;
        }

        // Update Primary Producer to the login user (claiming user)
        if (Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Primary_Producer__c.isUpdateable()) {
            policy.VRNA__Primary_Producer__c = userId;
        }

        // Update Branch from Employee Account (only if Employee Account has a value)
        // If Employee Account has null Branch, we don't update Policy Branch to preserve existing value
        if (empInfo.branch != null && Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Branch__c.isUpdateable()) {
            policy.VRNA__Branch__c = empInfo.branch;
        }

        // Update Agency from Employee Account (only if Employee Account has a value)
        // If Employee Account has null Agency, we don't update Policy Agency to preserve existing value
        if (empInfo.agency != null && Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Agency__c.isUpdateable()) {
            policy.VRNA__Agency__c = empInfo.agency;
        }

        // Set Account Manager based on Department
        setAccountManagerBasedOnDepartment(policy, empInfo);
    }

    /**
     * @description Validates CRUD and FLS permissions for Policy updates
     */
    private static void validatePermissions() {
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Policy records.');
        }
        if (!Schema.sObjectType.VRNA__Policy__c.fields.OwnerId.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Owner field.');
        }
    }

    /**
     * @description Sets Account Manager on Policy based on Department
     * @param policy Policy record to update
     * @param empInfo Employee Account information
     */
    private static void setAccountManagerBasedOnDepartment(VRNA__Policy__c policy, EmployeeAccountInfo empInfo) {
        String department = policy.VRNA__Department__c;
        Id accountManagerId = null;

        // Personal department uses PL Account Manager (VRNA__Account_Manager__c)
        // Commercial department uses CL Account Manager (CL_Account_Manager__c)
        if (department == 'Personal') {
            accountManagerId = empInfo.plAccountManagerId;
            if (
                accountManagerId != null &&
                Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Account_Manager__c.isUpdateable()
            ) {
                policy.VRNA__Account_Manager__c = accountManagerId;
            }
        } else if (department == 'Commercial') {
            accountManagerId = empInfo.clAccountManagerId;
            // Note: Policy only has VRNA__Account_Manager__c field, so we use it for CL as well
            if (
                accountManagerId != null &&
                Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Account_Manager__c.isUpdateable()
            ) {
                policy.VRNA__Account_Manager__c = accountManagerId;
            }
        }
    }

    /**
     * @description Retrieves Employee Account information for a user
     * @param userId User ID
     * @param department Policy Department to determine which Account Manager to use
     * @return EmployeeAccountInfo object with Branch, Agency, and Account Managers
     */
    private static EmployeeAccountInfo getEmployeeAccountInfo(Id userId, String department) {
        if (userId == null || !Schema.sObjectType.Account.isAccessible()) {
            return null;
        }

        // CRUD check
        if (!Schema.sObjectType.Account.isAccessible()) {
            return null;
        }

        List<Account> employeeAccounts = [
            SELECT Branch__c, Agency__c, VRNA__Account_Manager__c, CL_Account_Manager__c
            FROM Account
            WHERE RecordType.DeveloperName = 'Employee' AND VRNA__Producers_User_Record__c = :userId
        ];

        if (employeeAccounts == null || employeeAccounts.isEmpty()) {
            return null;
        }

        Account empAccount = employeeAccounts[0];
        EmployeeAccountInfo info = new EmployeeAccountInfo();
        info.branch = empAccount.Branch__c;
        info.agency = empAccount.Agency__c;
        info.plAccountManagerId = empAccount.VRNA__Account_Manager__c;
        info.clAccountManagerId = empAccount.CL_Account_Manager__c;

        return info;
    }

    /**
     * @description Inner class to hold Employee Account information
     */
    private class EmployeeAccountInfo {
        public String branch;
        public String agency;
        public Id plAccountManagerId;
        public Id clAccountManagerId;
    }
}
