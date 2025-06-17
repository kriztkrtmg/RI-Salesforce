/**
 * @name        RI_CallLogJunctionHelper
 * @description Helper class to create Call_Log_Junction__c and Event records for matched accounts.
 */
public with sharing class RI_CallLogJunctionHelper {
    /**
     * @description Creates Call_Log_Junction__c and Event records for matched accounts.
     *
     * @param callLogs List of Call_Log__c records to process.
     */
    public static void createCallLogJunctionAndEvents(List<Call_Log__c> callLogs) {
        if (callLogs.isEmpty()) {
            return;
        }

        Map<String, List<Call_Log__c>> phoneToLogs = groupCallLogsByCustomerNumber(callLogs);
        if (phoneToLogs.isEmpty()) {
            return;
        }

        Set<String> customerNumbers = phoneToLogs.keySet();
        List<Account> matchedAccounts = getAccountsByPhone(customerNumbers);

        List<Call_Log_Junction__c> junctions = new List<Call_Log_Junction__c>();
        List<Event> events = new List<Event>();

        for (Account acc : matchedAccounts) {
            List<Call_Log__c> logs = phoneToLogs.get(acc.Normalized_Phone_Number__c);
            if (logs != null) {
                for (Call_Log__c log : logs) {
                    junctions.add(createJunction(log, acc));
                    events.add(createEvent(log, acc));
                }
            }
        }

        insertIfNotEmpty(junctions, 'Junction Insert');
        insertIfNotEmpty(events, 'Event Insert');
    }

    private static Map<String, List<Call_Log__c>> groupCallLogsByCustomerNumber(List<Call_Log__c> logs) {
        Map<String, List<Call_Log__c>> grouped = new Map<String, List<Call_Log__c>>();
        for (Call_Log__c log : logs) {
            String customerNumber = log.Customer_Number__c;
            if (String.isNotBlank(customerNumber)) {
                if (!grouped.containsKey(customerNumber)) {
                    grouped.put(customerNumber, new List<Call_Log__c>());
                }
                grouped.get(customerNumber).add(log);
            }
        }
        return grouped;
    }

    private static List<Account> getAccountsByPhone(Set<String> phoneNumbers) {
        if (Schema.sObjectType.Account.isAccessible()) {
            return [
                SELECT Id, Normalized_Phone_Number__c
                FROM Account
                WHERE Normalized_Phone_Number__c IN :phoneNumbers
            ];
        }
        return new List<Account>();
    }

    private static Call_Log_Junction__c createJunction(Call_Log__c log, Account acc) {
        return new Call_Log_Junction__c(
            Call_Log__c = log.Id,
            Account__c = acc.Id,
            Customer_Number__c = log.Customer_Number__c
        );
    }

    private static Event createEvent(Call_Log__c log, Account acc) {
        return new Event(
            Subject = 'Event for Call Log: ' + log.Name,
            WhatId = acc.Id,
            StartDateTime = log.Interaction_Creation_Time__c,
            EndDateTime = log.Interaction_Finished_Time__c,
            Description = '8x8 call interaction: ' + log.Interaction_Id__c,
            Call_Log__c = log.Id,
            Type = 'Call'
        );
    }

    private static void insertIfNotEmpty(List<SObject> records, String context) {
        if (!records.isEmpty()) {
            handleInsertErrors(Database.insert(records, false), context);
        }
    }

    /**
     * @description Logs DML errors using Logger utility.
     *
     * @param results   DML operation result list.
     * @param operation Description of the DML operation (for logging).
     */
    private static void handleInsertErrors(List<Database.SaveResult> results, String operation) {
        for (Database.SaveResult res : results) {
            if (res.isSuccess()) {
                Logger.info('Success: ' + operation + ' - ID: ' + res.getId());
            } else {
                for (Database.Error err : res.getErrors()) {
                    Logger.error('Error during ' + operation + ': ' + err.getMessage());
                }
            }
        }
        Logger.saveLog();
    }
}
