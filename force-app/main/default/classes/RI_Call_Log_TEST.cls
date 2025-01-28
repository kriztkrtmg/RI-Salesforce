@isTest
private class RI_Call_Log_TEST {
    
    @TestSetup
    static void setupTestData() {
        // Create test Account
        Account testAcc1 = RI_TestUtility.createAccount('Test Account1');
        testAcc1.Phone = '1231231231';
        Account testAcc2 = RI_TestUtility.createAccount('Test Account2');
        testAcc2.Phone = '1231231231';
        List<Account> accountsToInsert = new List<Account> {testAcc1, testAcc2};
        insert accountsToInsert;
    }
    
    @isTest
    static void testCreateCallLogJunctionAndEvents() {
        // Create test Call_Log__c records
        List<Call_Log__c> testCallLogs = new List<Call_Log__c>();
        for (Integer i = 0; i < 3; i++) {
            testCallLogs.add(new Call_Log__c(
                Customer_Number__c = '1231231231',
                Interaction_Creation_Time__c = DateTime.now(),
                Interaction_Finished_Time__c = DateTime.now().addMinutes(5),
                Interaction_Id__c = 'INT-' + i
            ));
        }
        
        // Insert Call_Log__c records
        Test.startTest();
        insert testCallLogs;
        Test.stopTest();
        
        // Verify Call_Log_Junction__c records
        List<Call_Log_Junction__c> junctions = [SELECT Id, Call_Log__c, Account__c, Customer_Number__c FROM Call_Log_Junction__c];
        System.assertEquals(6, junctions.size(), 'Expected 6 Call_Log_Junction__c records');
        
        // Verify Event records
        List<Event> events = [SELECT Id, Subject, WhatId, StartDateTime, EndDateTime, Description, Call_Log__c, Type FROM Event];
        System.assertEquals(6, events.size(), 'Expected 6 Event records');
    }
    
    @isTest
    static void testNoMatchingAccount() {
        // Create test Call_Log__c with non-matching phone number
        Call_Log__c testCallLog = new Call_Log__c(
            Customer_Number__c = '9876543210', // Non-matching number
            Interaction_Creation_Time__c = DateTime.now(),
            Interaction_Finished_Time__c = DateTime.now().addMinutes(5),
            Interaction_Id__c = 'INT-TEST'
        );
        
        Test.startTest();
        insert testCallLog;
        Test.stopTest();
        
        // Verify no Call_Log_Junction__c or Event was created
        List<Call_Log_Junction__c> junctions = [SELECT Id FROM Call_Log_Junction__c];
        List<Event> events = [SELECT Id FROM Event];
        
        System.assertEquals(0, junctions.size(), 'Expected no Call_Log_Junction__c records');
        System.assertEquals(0, events.size(), 'Expected no Event records');
    }
    
    @isTest
    static void testNullCustomerNumber() {
        // Create test Call_Log__c with null Customer_Number__c
        Call_Log__c testCallLog = new Call_Log__c(
            Customer_Number__c = null,
            Interaction_Creation_Time__c = DateTime.now(),
            Interaction_Finished_Time__c = DateTime.now().addMinutes(5),
            Interaction_Id__c = 'INT-TEST'
        );
        
        Test.startTest();
        insert testCallLog;
        Test.stopTest();
        
        // Verify no Call_Log_Junction__c or Event was created
        List<Call_Log_Junction__c> junctions = [SELECT Id FROM Call_Log_Junction__c];
        List<Event> events = [SELECT Id FROM Event];
        
        System.assertEquals(0, junctions.size(), 'Expected no Call_Log_Junction__c records');
        System.assertEquals(0, events.size(), 'Expected no Event records');
    }
}