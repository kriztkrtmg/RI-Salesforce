/**
 * @description       : Service class for Account field updates.
 * @author            : Ranjan Koirala
 * @group             : Account Trigger Services
 * @last modified on  : 08-27-2025
 * @last modified by  : Ranjan Koirala
 **/
public without sharing class TF_AccountFieldUpdateService {
    @TestVisible
    private static Boolean bypassOwnerEnforcement = false;

    /**
     * @description Updates the Account fields based on the specific field changes
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    public static void updateAccountFields(List<SObject> current, Map<Id, SObject> historyMap) {
        sanitizeShippingStreet(current);
        updateRecordTypeBasedFields(current, historyMap);
        updateOwnerBasedFields(current, historyMap);
        updateEmployeeAccountOwner(current, historyMap);
        enforceOwnerFromPrimaryProducer(current, historyMap);
    }

    /**
     * @description Forces OwnerId to equal VRNA__Primary_Producer__c on prospective/customer
     * accounts (Individual or Business — Suspect/Prospect or Customer record types) whenever
     * the Primary Producer or Account Manager changes, or on insert when Primary Producer is
     * populated.
     *
     * Out of scope: Employee, Agent, Referral Partner, Carrier/Broker/Billing Company, and
     * Vendor record types — those keep their existing ownership rules.
     *
     * Records where Primary_Producer is null are left alone so the Unclaimed Account /
     * Veruna Admin housekeeping lifecycle and pre-claim quick-create flows continue to work.
     *
     * @param current List of Account records (Trigger.new)
     * @param historyMap Map of old Account records by ID (null on before insert)
     */
    public static void enforceOwnerFromPrimaryProducer(List<SObject> current, Map<Id, SObject> historyMap) {
        if (bypassOwnerEnforcement) {
            return;
        }

        List<Account> scope;
        if (historyMap == null) {
            scope = (List<Account>) current;
        } else {
            scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
                current,
                historyMap,
                new List<String>{ 'VRNA__Primary_Producer__c', 'VRNA__Account_Manager__c' },
                TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
            );
        }

        bypassOwnerEnforcement = true;
        try {
            for (Account account : scope) {
                if (account.Record_Type_Initial__c != 'Individual' && account.Record_Type_Initial__c != 'Business') {
                    continue;
                }
                if (account.VRNA__Primary_Producer__c == null) {
                    continue;
                }
                if (account.OwnerId != account.VRNA__Primary_Producer__c) {
                    account.OwnerId = account.VRNA__Primary_Producer__c;
                }
            }
        } finally {
            bypassOwnerEnforcement = false;
        }
    }

    /**
     * @description Updates the Account fields based on the RecordType change
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    private static void updateRecordTypeBasedFields(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'RecordTypeId' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        updateRecordTypeInitial(scope);
    }

    /**
     * @description Updates the RecordType initial field for the Account records
     * @param accounts List of Account records
     */
    private static void updateRecordTypeInitial(List<Account> accounts) {
        Map<Id, RecordType> accountRecordTypesMap = UTILS_RecordTypeCache.getRecordTypesById('Account');
        for (Account account : accounts) {
            RecordType rt = accountRecordTypesMap.get(account.RecordTypeId);
            String recordTypeName = (rt != null) ? rt.Name : null;
            account.Record_Type_Initial__c = String.isNotBlank(recordTypeName) ? recordTypeName.split(' ')[0] : null;
        }
    }

    /**
     * @description Updates the Account fields based on the OwnerId change
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    private static void updateOwnerBasedFields(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'OwnerId' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        updateAMProducerCSRFields(scope);
        updateAgencyBranchFields(scope);
    }

    /**
     * @description Updates the AM Producer CSR fields for the Account records
     * @param accounts List of Account records
     */
    private static void updateAMProducerCSRFields(List<Account> accounts) {
        Map<Id, Account> ownersEmployeeAccountsMap = getOwnersEmployeeAccountsMap(accounts);
        for (Account account : accounts) {
            Account ownerEmployeeAccount = ownersEmployeeAccountsMap.get(account.OwnerId);
            if (
                (account.Record_Type_Initial__c == 'Individual' || account.Record_Type_Initial__c == 'Business') &&
                ownerEmployeeAccount != null
            ) {
                account.VRNA__Account_Manager__c = account.Record_Type_Initial__c == 'Individual'
                    ? ownerEmployeeAccount.VRNA__Account_Manager__c
                    : ownerEmployeeAccount.CL_Account_Manager__c;
                account.VRNA__Primary_Producer__c = ownerEmployeeAccount.VRNA__Producers_User_Record__c;
                account.Customer_Service_Rep__c = account.Record_Type_Initial__c == 'Individual'
                    ? ownerEmployeeAccount.Customer_Service_Rep__c
                    : ownerEmployeeAccount.CL_Customer_Service_Rep__c;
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

        if (!Schema.sObjectType.Account.isAccessible()) {
            return new Map<Id, Account>();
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
                AND VRNA__Producers_User_Record__c IN :ownerIds
                AND (VRNA__Account_Manager__c != NULL
                OR CL_Account_Manager__c != NULL
                OR Customer_Service_Rep__c != NULL
                OR CL_Customer_Service_Rep__c != NULL)
            ORDER BY CreatedDate DESC
        ];
        Map<Id, Account> employeeAccountsMap = new Map<Id, Account>();
        for (Account employeeAccount : employeeAccounts) {
            if (!employeeAccountsMap.containsKey(employeeAccount.VRNA__Producers_User_Record__c)) {
                employeeAccountsMap.put(employeeAccount.VRNA__Producers_User_Record__c, employeeAccount);
            }
        }

        return employeeAccountsMap;
    }

    /**
     * @description Updates the Agency Branch fields for the Account records
     * @param accounts List of Account records
     */
    private static void updateAgencyBranchFields(List<Account> accounts) {
        Map<Id, User> ownersUsersMap = getOwnersUsersMap(accounts);
        for (Account account : accounts) {
            User ownerUser = ownersUsersMap.get(account.OwnerId);
            if (
                (account.Record_Type_Initial__c == 'Individual' || account.Record_Type_Initial__c == 'Business') &&
                ownerUser != null
            ) {
                account.Agency__c = ownerUser.VRNA__Agency__c;
                account.Branch__c = ownerUser.VRNA__Branch__c;
            }
        }
    }

    /**
     * @description Gets the owners Users by owner ID
     * @param accounts List of Account records
     * @return Map of owner ID to User record
     */
    private static Map<Id, User> getOwnersUsersMap(List<Account> accounts) {
        Set<Id> ownerIds = new Set<Id>();
        for (Account account : accounts) {
            ownerIds.add(account.OwnerId);
        }

        if (Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>([SELECT Id, VRNA__Agency__c, VRNA__Branch__c FROM User WHERE Id IN :ownerIds]);
        }

        return new Map<Id, User>();
    }

    /**
     * @description Updates the Employee Account owner for the Account records
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    private static void updateEmployeeAccountOwner(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'VRNA__Producers_User_Record__c' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        assignEmployeeAccountOwner(scope);
    }

    /**
     * @description Assigns the Employee Account owner for the Account records
     * @param accounts List of Account records
     */
    private static void assignEmployeeAccountOwner(List<Account> accounts) {
        for (Account account : accounts) {
            if (account.Record_Type_Initial__c == 'Employee') {
                account.OwnerId = account.VRNA__Producers_User_Record__c;
            }
        }
    }

    /**
     * @description Updates the County field via Address Verification
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    public static void updateCountyFieldViaAddressVerification(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'ShippingStreet', 'ShippingCity', 'ShippingStateCode', 'ShippingPostalCode' },
            TF_TriggerScopeUtils.FieldChangeMode.ALL_CHANGE
        );

        List<Id> validAccountIds = new List<Id>();
        for (Account acc : scope) {
            validAccountIds.add(acc.Id);
        }

        if (!validAccountIds.isEmpty()) {
            RI_AddressVerificationService.processAddressVerifications('Account', new Set<Id>(validAccountIds));
        }
    }

    /**
     * @description Syncs the NIPR for the Account records
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    public static void syncNIPR(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'National_Producer_Number__c' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        Set<Id> validAccountIds = new Set<Id>();
        for (Account account : scope) {
            if (account.Record_Type_Initial__c == 'Employee' && account.VRNA__Active_Employee__c == true) {
                validAccountIds.add(account.Id);
            }
        }

        if (!validAccountIds.isEmpty()) {
            RI_EmployeeAccountNIPRSync.syncNIPR(validAccountIds);
        }
    }

    /**
     * @description Sanitizes ShippingStreet field by removing line breaks and replacing with spaces
     * @param accounts List of Account records
     */
    private static void sanitizeShippingStreet(List<Account> accounts) {
        for (Account account : accounts) {
            if (account.ShippingStreet != null) {
                account.ShippingStreet = account.ShippingStreet
                    .replaceAll('\\r\\n|\\r|\\n', ' ')
                    .replaceAll('\\s+', ' ')
                    .trim();
            }
        }
    }
}
