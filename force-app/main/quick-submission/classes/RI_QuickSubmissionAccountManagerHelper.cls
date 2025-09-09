/**
 * @description Helper class for account manager and CSR assignment logic
 * @author Salesforce Developer
 * @date 2025
 */
public with sharing class RI_QuickSubmissionAccountManagerHelper {
    /**
     * @description Assigns Account Manager and CSR to the account
     * @param account - Account record to assign AM and CSR to
     */
    public static void assignAccountManagerAndCSR(Account account) {
        try {
            Account employeeAccount = getEmployeeAccountForOwner(account.OwnerId);
            if (employeeAccount != null) {
                assignAMAndCSRBasedOnRecordType(account, employeeAccount);
                updateAccountWithAssignments(account);
            }
        } catch (Exception e) {
            Logger.debug('Error assigning Account Manager and CSR: ' + e.getMessage());
        }
    }

    /**
     * @description Gets the employee account for the given owner ID
     * @param ownerId - ID of the account owner
     * @return Account - Employee account with AM and CSR information
     */
    private static Account getEmployeeAccountForOwner(Id ownerId) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            return null;
        }

        List<Account> employeeAccounts = [
            SELECT
                Id,
                VRNA__Account_Manager__c,
                CL_Account_Manager__c,
                VRNA__Producers_User_Record__c,
                Customer_Service_Rep__c,
                CL_Customer_Service_Rep__c
            FROM Account
            WHERE
                Type = 'Employee'
                AND VRNA__Producers_User_Record__c = :ownerId
                AND (VRNA__Account_Manager__c != NULL
                OR CL_Account_Manager__c != NULL
                OR Customer_Service_Rep__c != NULL
                OR CL_Customer_Service_Rep__c != NULL)
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        return employeeAccounts.isEmpty() ? null : employeeAccounts[0];
    }

    /**
     * @description Assigns AM and CSR based on record type
     * @param account - Account to assign to
     * @param employeeAccount - Employee account with assignment data
     */
    private static void assignAMAndCSRBasedOnRecordType(Account account, Account employeeAccount) {
        String recordTypeInitial = getRecordTypeInitial(account.RecordTypeId);

        if (recordTypeInitial == 'Individual') {
            assignPersonalLinesAMAndCSR(account, employeeAccount);
        } else if (recordTypeInitial == 'Business') {
            assignCommercialLinesAMAndCSR(account, employeeAccount);
        }

        account.VRNA__Primary_Producer__c = account.OwnerId;
    }

    /**
     * @description Assigns Personal Lines AM and CSR
     * @param account - Account to assign to
     * @param employeeAccount - Employee account with assignment data
     */
    private static void assignPersonalLinesAMAndCSR(Account account, Account employeeAccount) {
        account.VRNA__Account_Manager__c = employeeAccount.VRNA__Account_Manager__c;
        account.Customer_Service_Rep__c = employeeAccount.Customer_Service_Rep__c;
    }

    /**
     * @description Assigns Commercial Lines AM and CSR
     * @param account - Account to assign to
     * @param employeeAccount - Employee account with assignment data
     */
    private static void assignCommercialLinesAMAndCSR(Account account, Account employeeAccount) {
        account.VRNA__Account_Manager__c = employeeAccount.CL_Account_Manager__c;
        account.Customer_Service_Rep__c = employeeAccount.CL_Customer_Service_Rep__c;
    }

    /**
     * @description Updates account with AM and CSR assignments
     * @param account - Account to update
     */
    private static void updateAccountWithAssignments(Account account) {
        if (Schema.sObjectType.Account.isUpdateable()) {
            update account;
        }
    }

    /**
     * @description Gets the record type initial from record type ID
     * @param recordTypeId - Record type ID
     * @return String - Record type initial (Individual/Business)
     */
    private static String getRecordTypeInitial(Id recordTypeId) {
        try {
            if (!Schema.sObjectType.RecordType.isAccessible()) {
                return null;
            }
            RecordType rt = [SELECT Name FROM RecordType WHERE Id = :recordTypeId LIMIT 1];
            return String.isNotBlank(rt.Name) ? rt.Name.split(' ')[0] : null;
        } catch (Exception e) {
            Logger.debug('Error getting record type initial: ' + e.getMessage());
            return null;
        }
    }
}
