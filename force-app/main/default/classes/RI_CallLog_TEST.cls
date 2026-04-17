/**
 * @description       :
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 04-17-2026
 * @last modified by  : Ranjan Koirala
 **/
@isTest
private class RI_CallLog_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test Account
        Account testAcc1 = RI_TestUtility.createAccount('Test Account1');
        testAcc1.VRNA__Email__c = 'accountOneTest@test.com';
        testAcc1.Phone = '1231231231';
        Account testAcc2 = RI_TestUtility.createAccount('Test Account2');
        testAcc2.VRNA__Email__c = 'accountTwoTest@test.com';
        testAcc2.Phone = '1231231231';
        List<Account> accountsToInsert = new List<Account>{ testAcc1, testAcc2 };
        insert accountsToInsert;

        // Create test Contact
        Contact testContact1 = RI_TestUtility.createContactFromAccount(testAcc1);
        Contact testContact2 = RI_TestUtility.createContactFromAccount(testAcc2);
        List<Contact> contactsToInsert = new List<Contact>{ testContact1, testContact2 };
        insert contactsToInsert;
    }

    @isTest
    static void testCreateCallLogJunctionAndEvents() {
        // Create test Call_Log__c records
        List<Call_Log__c> testCallLogs = new List<Call_Log__c>();
        for (Integer i = 0; i < 3; i++) {
            Call_Log__c cl = RI_TestUtility.createCallLog('INT-' + i);
            cl.Customer_Number__c = '1231231231';
            testCallLogs.add(cl);
        }

        // Insert Call_Log__c records
        Test.startTest();
        insert testCallLogs;
        Test.stopTest();

        // Verify Call_Log_Junction__c records
        List<Call_Log_Junction__c> junctions = [
            SELECT Id, Call_Log__c, Account__c, Customer_Number__c
            FROM Call_Log_Junction__c
        ];
        System.assertEquals(6, junctions.size(), 'Expected 6 Call_Log_Junction__c records');

        // Verify Event records
        List<Event> events = [
            SELECT Id, Subject, WhatId, StartDateTime, EndDateTime, Description, Call_Log__c, Type
            FROM Event
        ];
        System.assertEquals(6, events.size(), 'Expected 6 Event records');
    }

    @isTest
    static void testNoMatchingAccount() {
        // Create test Call_Log__c with non-matching phone number
        Call_Log__c testCallLog = RI_TestUtility.createCallLog('INT-TEST');
        testCallLog.Customer_Number__c = '9876543210'; // Non-matching number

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
        Call_Log__c testCallLog = RI_TestUtility.createCallLog('INT-TEST');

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
    static void testUpdatePolicyCallLogOutcomesUpdate() {
        // Create test Policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();
        insert testPolicy;

        // Create test Call_Log__c with matching Policy but non-Answered status
        Call_Log__c testCallLog = RI_TestUtility.createCallLog('INT-TEST');
        testCallLog.Policy__c = testPolicy.Id;
        testCallLog.Call_Status__c = 'Not Answered';
        insert testCallLog;

        // Update Call_Log__c to Answered status
        testCallLog.Call_Status__c = 'Answered - Connected';

        Test.startTest();
        update testCallLog;
        Test.stopTest();

        // Verify Policy was updated
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Risk_Review_Call_Outcome_Logged__c
            FROM VRNA__Policy__c
            WHERE Id = :testPolicy.Id
        ];
        System.assertEquals(
            'Connected',
            updatedPolicy.Risk_Review_Call_Outcome_Logged__c,
            'Policy should be marked as Connected after call log update'
        );
    }

    @isTest
    static void testUpdatePolicyCallLogOutcomesNoUpdate() {
        // Create test Policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();
        insert testPolicy;

        // Create test Call_Log__c with matching Policy but non-Answered status
        Call_Log__c testCallLog = RI_TestUtility.createCallLog('INT-TEST');
        testCallLog.Policy__c = testPolicy.Id;
        testCallLog.Call_Status__c = 'Not Answered';

        Test.startTest();
        insert testCallLog;
        Test.stopTest();

        // Verify Policy was not updated
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Risk_Review_Call_Outcome_Logged__c
            FROM VRNA__Policy__c
            WHERE Id = :testPolicy.Id
        ];
        System.assertEquals(
            null,
            updatedPolicy.Risk_Review_Call_Outcome_Logged__c,
            'Policy should not be updated for non-Answered call status'
        );
    }

    @isTest
    static void testUpdatePolicyCallLogOutcomesMultipleRecords() {
        // Create test Policies
        List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();
        for (Integer i = 0; i < 3; i++) {
            testPolicies.add(new VRNA__Policy__c());
        }
        insert testPolicies;

        // Create test Call_Log__c records with non-Answered status
        List<Call_Log__c> testCallLogs = new List<Call_Log__c>();
        for (Integer i = 0; i < 3; i++) {
            Call_Log__c cl = RI_TestUtility.createCallLog('INT-' + i);
            cl.Policy__c = testPolicies[i].Id;
            cl.Call_Status__c = 'Not Answered';
            testCallLogs.add(cl);
        }
        insert testCallLogs;

        // Update all records to Answered status
        for (Call_Log__c cl : testCallLogs) {
            cl.Call_Status__c = 'Answered - Connected';
        }

        Test.startTest();
        update testCallLogs;
        Test.stopTest();

        // Verify all Policies were updated
        List<VRNA__Policy__c> updatedPolicies = [
            SELECT Id, Risk_Review_Call_Outcome_Logged__c
            FROM VRNA__Policy__c
            WHERE Id IN :testPolicies
        ];

        for (VRNA__Policy__c policy : updatedPolicies) {
            System.assertEquals(
                'Connected',
                policy.Risk_Review_Call_Outcome_Logged__c,
                'All policies should be marked as Connected after call log updates'
            );
        }
    }

    @isTest
    static void testUpdatePolicyCallLogOutcomesNoStatusChange() {
        // Create test Policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();
        testPolicy.Risk_Review_Call_Outcome_Logged__c = 'Connected';
        insert testPolicy;

        // Create test Call_Log__c with Answered status
        Call_Log__c testCallLog = RI_TestUtility.createCallLog('INT-TEST');
        testCallLog.Policy__c = testPolicy.Id;
        testCallLog.Call_Status__c = 'Answered - Connected';
        insert testCallLog;

        // Update Call_Log__c with same status
        testCallLog.Call_Status__c = 'Answered - Connected';

        Test.startTest();
        update testCallLog;
        Test.stopTest();

        // Verify Policy was not updated again
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Risk_Review_Call_Outcome_Logged__c
            FROM VRNA__Policy__c
            WHERE Id = :testPolicy.Id
        ];
        System.assertEquals(
            'Connected',
            updatedPolicy.Risk_Review_Call_Outcome_Logged__c,
            'Policy should remain Connected when call status does not change'
        );
    }

    // @isTest
    // static void testSendCommunication() {
    //     VRNA__Policy__c testPolicy = new VRNA__Policy__c();
    //     insert testPolicy;

    //     Test.startTest();
    //     // Create test Call_Log__c record
    //     Call_Log__c cl = RI_TestUtility.createCallLog('INT-TEST');
    //     cl.Policy__c = testPolicy.Id;
    //     cl.Customer_Number__c = '1231231231';
    //     insert cl;

    //     // Update Call_Log__c record to Answered status
    //     cl.Call_Status__c = 'Answered - Connected';
    //     cl.Email_Subject__c = 'Test Subject';
    //     cl.Email_Body__c = 'Test Body';
    //     cl.SMS_Body__c = 'Test SMS Body';
    //     update cl;

    //     // Verify Call_Log__c record was updated
    //     Call_Log__c updatedCl = [SELECT Id, Is_Communication_Triggered__c FROM Call_Log__c WHERE Id = :cl.Id];
    //     System.assertEquals(
    //         true,
    //         updatedCl.Is_Communication_Triggered__c,
    //         'Is_Communication_Triggered__c should be true'
    //     );

    //     // Verify Event record was created
    //     List<Event> events = [SELECT Id, Description FROM Event ORDER BY LastModifiedDate DESC LIMIT 1];
    //     System.assertEquals(1, events.size(), 'Expected 1 Event record');
    // }
}
