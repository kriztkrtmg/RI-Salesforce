public with sharing class RI_Call_Log {
    
    public static void execute(List<Call_Log__c> newCallLogs) {
        
        if (Trigger.isAfter && Trigger.isInsert) {
            createCallLogJunctionAndEvents(newCallLogs);
        }
    }
    
    private static void createCallLogJunctionAndEvents(List<Call_Log__c> newCallLogs) {
        
        Map<String, List<Call_Log__c>> phoneToCallLogMap = new Map<String, List<Call_Log__c>>();
        for (Call_Log__c callLog : newCallLogs) {
            if (String.isNotBlank(callLog.Customer_Number__c)) {
                if (!phoneToCallLogMap.containsKey(callLog.Customer_Number__c)) {
                    phoneToCallLogMap.put(callLog.Customer_Number__c, new List<Call_Log__c>());
                }
                phoneToCallLogMap.get(callLog.Customer_Number__c).add(callLog);
            }
        }
        
        if (phoneToCallLogMap.isEmpty()) {
            return;
        }
        
        List<Call_Log_Junction__c> junctionRecords = new List<Call_Log_Junction__c>();
        List<Event> eventsRecords = new List<Event>();
        for (Account acc : [SELECT Id, Normalized_Phone_Number__c FROM Account WHERE Normalized_Phone_Number__c IN :phoneToCallLogMap.keySet()]) {
            
            // Get the matching Call Logs for the current Account based on Customer_Number__c
            List<Call_Log__c> relatedCallLogs = phoneToCallLogMap.get(acc.Normalized_Phone_Number__c);
            
            // Create junction records and events for each matching Call Log
            for (Call_Log__c callLog : relatedCallLogs) {

                junctionRecords.add(new Call_Log_Junction__c(
                    Call_Log__c = callLog.Id, 
                    Account__c = acc.Id,
                    Customer_Number__c = callLog.Customer_Number__c
                ));

                eventsRecords.add(new Event(
                    Subject = 'Event for Call Log: '+ callLog.Name,
                    WhatId = acc.Id,
                    StartDateTime = callLog.Interaction_Creation_Time__c,
                    EndDateTime = callLog.Interaction_Finished_Time__c,
                    Description = '8x8 call interaction: ' + callLog.Interaction_Id__c,
                    Call_Log__c = callLog.Id,
                    Type = 'Call'
                ));
            }
        }

        // Insert the junction records
        if (!junctionRecords.isEmpty()) {
            Database.SaveResult[] insertResults = Database.insert(junctionRecords, false);
			handleInsertErrors(insertResults, 'Junction Insert');
        }
        
        // Insert the junction records
        if (!eventsRecords.isEmpty()) {
            Database.SaveResult[] insertResults = Database.insert(eventsRecords, false);
            handleInsertErrors(insertResults, 'Event Insert');
        }
    }
    
    private static void handleInsertErrors(Database.SaveResult[] results, String operation) {
		for (Database.SaveResult result : results) {
			if (!result.isSuccess()) {
				Logger.error('Error during: ' + operation + ' ' + result.getErrors());
			} else {
				Logger.info('Success: ' + operation + ' ' + result.getId());
			}
		}
		Logger.saveLog();
	}
    
}