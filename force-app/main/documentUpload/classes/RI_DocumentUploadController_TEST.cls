@isTest
public class RI_DocumentUploadController_TEST {
    @testSetup
    static void setupTestData() {
        // Create a test Account to use as WhatId
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;
        Map<String, Object> eventData = new Map<String, Object>();
        eventData.put('whatId', testAccount.Id);
        eventData.put('subject', 'New Event');
        eventData.put('description', 'New Description');
        eventData.put('documentId', 'DOC123');
        RI_DocumentUploadController.createEvent(eventData);
    }

    @isTest
    static void testCreateEvent() {
        // Get the test Account from setup
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Run the method inside startTest/stopTest for governor limits
        Test.startTest();
        Map<String, Object> eventData = new Map<String, Object>();
        eventData.put('whatId', testAccount.Id);
        eventData.put('subject', 'New Event');
        eventData.put('description', 'New Description');
        eventData.put('documentId', 'DOC456');
        Event createdEvent = RI_DocumentUploadController.createEvent(eventData);
        Test.stopTest();

        // Assert the event was created correctly
        System.assertNotEquals(null, createdEvent, 'Event should not be null');
        System.assertEquals(testAccount.Id, createdEvent.WhatId, 'WhatId should match test Account');
        System.assertEquals('New Event', createdEvent.Subject, 'Subject should match');
        System.assertEquals('New Description', createdEvent.Description, 'Description should match');
        System.assertEquals(true, createdEvent.Document_E_O_Checked__c, 'Document_E_O_Checked__c should be true');
        System.assertEquals('DOC456', createdEvent.Veruna_Document_ID__c, 'Document ID should match');
    }

    @isTest
    static void testIsEAndOEvent() {
        // Get the test Account from setup
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Check if E&O Event exists (should return true)
        Test.startTest();
        Boolean eventExists = RI_DocumentUploadController.isEAndOEvent(testAccount.Id, 'DOC123');
        Test.stopTest();

        System.assertEquals(true, eventExists, 'isEAndOEvent should return true');
    }

    @isTest
    static void testIsEAndOEventFailed() {
        // Get the test Account from setup
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Check for a non-existent event (should return false)
        Test.startTest();
        Boolean noEvent = RI_DocumentUploadController.isEAndOEvent(testAccount.Id, 'DOC999');
        Test.stopTest();

        System.assertEquals(false, noEvent, 'isEAndOEvent should return false');
    }
}
