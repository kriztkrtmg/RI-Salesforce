/**
 * @description User manager for communication automation
 *              Handles user record mapping, assignment, and management logic
 * @author Renegade
 */
public with sharing class RI_CommAutomationUserManager {
    /**
     * @description Adds user records to the object records map based on recipient type
     * @param objectRecords Map to add the user records to
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static void addUserRecordsToObjectRecords(
        Map<String, Object> objectRecords,
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap
    ) {
        if (automation.Email_Automations__r.isEmpty()) {
            return;
        }

        String recipientType = automation.Email_Automations__r[0].Recipient_Type__c;

        // Map recipient types to appropriate user records
        switch on recipientType {
            when 'Primary Contact' {
                // No additional user records needed - this is intentional
                return;
            }
            when 'Primary Producer' {
                addProducerUser(objectRecords, targetRecord, producerUserMap);
            }
            when 'Account Manager' {
                addAccountManagerUser(objectRecords, targetRecord, accountManagerUserMap);
            }
            when 'Owner' {
                addOwnerUser(objectRecords, targetRecord, producerUserMap, accountManagerUserMap);
            }
            when 'CSR' {
                // CSR user mapping not currently implemented
                addDefaultUserRecords(objectRecords, targetRecord, producerUserMap, accountManagerUserMap);
            }
            when else {
                addDefaultUserRecords(objectRecords, targetRecord, producerUserMap, accountManagerUserMap);
            }
        }
    }

    /**
     * @description Adds producer user to object records
     * @param objectRecords Map to add the producer user to
     * @param targetRecord The target record
     * @param producerUserMap Map of producer users
     */
    private static void addProducerUser(
        Map<String, Object> objectRecords,
        sObject targetRecord,
        Map<Id, User> producerUserMap
    ) {
        if (producerUserMap.containsKey(targetRecord.Id)) {
            objectRecords.put('User', producerUserMap.get(targetRecord.Id));
        }
    }

    /**
     * @description Adds account manager user to object records
     * @param objectRecords Map to add the account manager user to
     * @param targetRecord The target record
     * @param accountManagerUserMap Map of account manager users
     */
    private static void addAccountManagerUser(
        Map<String, Object> objectRecords,
        sObject targetRecord,
        Map<Id, User> accountManagerUserMap
    ) {
        if (accountManagerUserMap.containsKey(targetRecord.Id)) {
            objectRecords.put('User', accountManagerUserMap.get(targetRecord.Id));
        }
    }

    /**
     * @description Adds owner user to object records
     * @param objectRecords Map to add the owner user to
     * @param targetRecord The target record
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void addOwnerUser(
        Map<String, Object> objectRecords,
        sObject targetRecord,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap
    ) {
        if (targetRecord.get('OwnerId') == null) {
            return;
        }

        Id ownerId = (Id) targetRecord.get('OwnerId');

        // Check if producer is the owner
        if (producerUserMap.containsKey(targetRecord.Id)) {
            User producerUser = producerUserMap.get(targetRecord.Id);
            if (producerUser.Id == ownerId) {
                objectRecords.put('User', producerUser);
                return;
            }
        }

        // Check if account manager is the owner
        if (accountManagerUserMap.containsKey(targetRecord.Id)) {
            User accountManagerUser = accountManagerUserMap.get(targetRecord.Id);
            if (accountManagerUser.Id == ownerId) {
                objectRecords.put('User', accountManagerUser);
            }
        }
    }

    /**
     * @description Adds default user records (producer and account manager)
     * @param objectRecords Map to add the user records to
     * @param targetRecord The target record
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void addDefaultUserRecords(
        Map<String, Object> objectRecords,
        sObject targetRecord,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap
    ) {
        if (producerUserMap.containsKey(targetRecord.Id)) {
            objectRecords.put('Producer', producerUserMap.get(targetRecord.Id));
        }
        if (accountManagerUserMap.containsKey(targetRecord.Id)) {
            objectRecords.put('AccountManager', accountManagerUserMap.get(targetRecord.Id));
        }
    }
}
