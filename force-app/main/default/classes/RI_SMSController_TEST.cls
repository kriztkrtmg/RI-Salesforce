@IsTest
public class RI_SMSController_TEST {
    @TestSetup
    static void setup() {
        // Create  account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;
        
        // Create Individual  Policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        testPolicy.Name = 'TestPolicy';
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
        testPolicy.VRNA__Department__c = 'Personal';
        insert testPolicy;
        
        // Create test SMS template
        SMS_Template__c template = RI_TestUtility.createSMSTemplate();
        insert template;
    }
    
    @IsTest
    static void testGetSMSTemplates() {
        Test.startTest();
        List<SMS_Template__c> templates = RI_SMSController.getSMSTemplates();
        Test.stopTest();
        
        System.assertEquals(1, templates.size(), 'Should return one active template');
        System.assertEquals('Test Template', templates[0].Name__c, 'Template name should match');
        System.assertEquals(true, templates[0].IsActive__c, 'Template should be active');
    }
    
    @IsTest
    static void testSendSMS() {
        Account testAccount = [SELECT Id FROM Account where name = 'Test Account' limit 1];
        String testPhoneNumber = '1234567890';
        String testMessage = 'Test message';
        
    
    
        Test.startTest();
        RI_SMSController.sendTwilioSMS(testPhoneNumber, testMessage, testAccount.Id);
        Test.stopTest();
        
        // Verify that an event was created
        List<TwilioSF__Message__c> twiloSMS = [SELECT Id, TwilioSF__Direction__c,TwilioSF__Body__c from TwilioSF__Message__c limit 1 ];
        System.assertEquals('Test message', twiloSMS[0].TwilioSF__Body__c , 'Body of SMS should match');
        System.assertEquals('outbound-api', twiloSMS[0].TwilioSF__Direction__c ,'Direction Should be Outbound API' );
        
    }
    
    @IsTest
    static void testCreateEvent() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c testPolicy  = [SELECT Id FROM VRNA__Policy__c where VRNA__Account__c =: testAccount.Id];
        String testMessage = 'Test event message';
        
        Test.startTest();
        Event createdEvent = RI_SMSController.createTwilioEvent(testPolicy.Id, testMessage);
        Test.stopTest();
        
        // Verify the created event
        System.assertEquals(testPolicy.Id, createdEvent.WhatId, 'Event should be linked to Policy');
        System.assertEquals('SMS in Queue', createdEvent.Subject, 'Event subject should be SMS in Queue');
        System.assertEquals(testMessage, createdEvent.Description, 'Event description should match message');
        System.assertEquals('SMS', createdEvent.Type, 'Event type should be SMS');
    }
    
    @IsTest
    static void testGetSMSTemplatesEmpty() {
        // Delete the template to test empty response
        delete [SELECT Id FROM SMS_Template__c];
        
        Test.startTest();
        List<SMS_Template__c> templates = RI_SMSController.getSMSTemplates();
        Test.stopTest();
    
        System.assertEquals(0, templates.size(), 'Should return empty list when no templates exist');
    }
}