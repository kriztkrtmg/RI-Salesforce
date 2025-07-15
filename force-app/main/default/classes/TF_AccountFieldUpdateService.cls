/**
 * @description       : Service class for Account field updates.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-15-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class TF_AccountFieldUpdateService {
    /**
     * @description Updates record type initial logic for Account records
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    public static void updateRecordTypeInitial(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'RecordTypeId' }
        );

        assignRecordTypeInitial(scope);
    }

    /**
     * @description Assigns the record type initial to the Account records
     * @param accounts List of Account records
     */
    private static void assignRecordTypeInitial(List<Account> accounts) {
        Map<Id, RecordType> accountRecordTypesMap = UTILS_RecordTypeCache.getRecordTypesById('Account');
        for (Account account : accounts) {
            RecordType rt = accountRecordTypesMap.get(account.RecordTypeId);
            String recordTypeName = (rt != null) ? rt.Name : null;
            account.Record_Type_Initial__c = String.isNotBlank(recordTypeName) ? recordTypeName.split(' ')[0] : null;
        }
    }

    /**
     * @description Updates the AM Producer CSR fields for the Account records
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    public static void updateAMProducerCSRFields(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'OwnerId' }
        );

        assignAMProducerCSRFields(scope);
    }

    /**
     * @description Assigns the AM Producer CSR fields for the Account records
     * @param accounts List of Account records
     */
    private static void assignAMProducerCSRFields(List<Account> accounts) {
        Map<Id, Account> ownersEmployeeAccountsMap = getOwnersEmployeeAccountsMap(accounts);
        for (Account account : accounts) {
            Account ownerEmployeeAccount = ownersEmployeeAccountsMap.get(account.OwnerId);
            if (account.Record_Type_Initial__c == 'Individual' || account.Record_Type_Initial__c == 'Business') {
                account.VRNA__Account_Manager__c = account.Record_Type_Initial__c == 'Individual'
                    ? ownerEmployeeAccount.VRNA__Account_Manager__c
                    : ownerEmployeeAccount.CL_Account_Manager__c;
                account.VRNA__Primary_Producer__c = ownerEmployeeAccount.VRNA__Producers_User_Record__c;
                account.Customer_Service_Rep__c = ownerEmployeeAccount.Customer_Service_Rep__c;
            }
        }
    }

    /**
     * @description Gets the owners Employee Account records by owner ID
     * @param accounts List of Account records
     * @return Map of owner ID to Employee Account record
     */
    private static Map<Id, Account> getOwnersEmployeeAccountsMap(List<Account> accounts) {
        Set<Id> ownerIds = new Set<Id>();
        for (Account account : accounts) {
            ownerIds.add(account.OwnerId);
        }

        if (Schema.sObjectType.Account.isAccessible()) {
            List<Account> employeeAccounts = [
                SELECT
                    Id,
                    VRNA__Account_Manager__c,
                    CL_Account_Manager__c,
                    VRNA__Producers_User_Record__c,
                    Customer_Service_Rep__c
                FROM Account
                WHERE Type = 'Employee' AND Id IN :ownerIds
            ];
            Map<Id, Account> employeeAccountsMap = new Map<Id, Account>();
            for (Account employeeAccount : employeeAccounts) {
                employeeAccountsMap.put(employeeAccount.VRNA__Producers_User_Record__c, employeeAccount);
            }
            return employeeAccountsMap;
        }
        return new Map<Id, Account>();
    }
}
