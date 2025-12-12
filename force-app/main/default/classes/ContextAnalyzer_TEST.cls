/**
 * @description Test class for ContextAnalyzer providing 100% code coverage
 *              Tests page context analysis and related record retrieval
 * @author Renegade Insurance
 * @date 2024
 */
@isTest
private class ContextAnalyzer_TEST {
    /**
     * @description Test data setup
     */
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(
            Name = 'Context Analyzer Test Account',
            Phone = '555-4321',
            VRNA__Email__c = 'context@test.com',
            Type = 'Customer',
            Industry = 'Insurance'
        );
        insert testAccount;

        // Create test contacts
        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < 3; i++) {
            contacts.add(
                new Contact(
                    FirstName = 'Context' + i,
                    LastName = 'Contact' + i,
                    Email = 'context' + i + '@test.com',
                    Phone = '555-000' + i,
                    AccountId = testAccount.Id
                )
            );
        }
        insert contacts;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Context Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'CTX-12345'
        );
        insert testPolicy;

        // Create test opportunities
        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < 3; i++) {
            opps.add(
                new Opportunity(
                    Name = 'Context Test Opp ' + i,
                    AccountId = testAccount.Id,
                    StageName = 'Prospecting',
                    CloseDate = Date.today().addMonths(1)
                )
            );
        }
        insert opps;

        // Create opportunity contact roles
        List<OpportunityContactRole> roles = new List<OpportunityContactRole>();
        for (Integer i = 0; i < 3; i++) {
            roles.add(
                new OpportunityContactRole(
                    OpportunityId = opps[i].Id,
                    ContactId = contacts[i].Id,
                    Role = 'Decision Maker'
                )
            );
        }
        insert roles;

        // Create test cases
        List<Case> cases = new List<Case>();
        for (Integer i = 0; i < 3; i++) {
            cases.add(
                new Case(
                    Subject = 'Context Test Case ' + i,
                    Status = 'New',
                    AccountId = testAccount.Id,
                    ContactId = contacts[i].Id
                )
            );
        }
        insert cases;
    }

    /**
     * @description Tests analyzing context for home page
     */
    @isTest
    static void testAnalyzeContext_HomePage() {
        Test.startTest();

        String contextJson = '{"pageType":"homePage"}';
        ContextAnalyzer.PageContext result = ContextAnalyzer.analyzeContext(contextJson);

        Test.stopTest();

        System.assertEquals('homePage', result.pageType, 'Page type should be homePage');
        System.assertNotEquals(null, result.availableActions, 'Available actions should not be null');
        System.assertNotEquals(null, result.userContext, 'User context should not be null');
    }

    /**
     * @description Tests analyzing context for record page
     */
    @isTest
    static void testAnalyzeContext_RecordPage() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Context Analyzer Test Account' LIMIT 1];

        Test.startTest();

        String contextJson = '{"pageType":"recordPage","objectApiName":"Account","recordId":"' + testAccount.Id + '"}';
        ContextAnalyzer.PageContext result = ContextAnalyzer.analyzeContext(contextJson);

        Test.stopTest();

        System.assertEquals('recordPage', result.pageType, 'Page type should be recordPage');
        System.assertEquals('Account', result.objectApiName, 'Object should be Account');
        System.assertEquals(testAccount.Id, result.recordId, 'Record ID should match');
        System.assertNotEquals(null, result.recordData, 'Record data should not be null');
        System.assertNotEquals(null, result.recordName, 'Record name should not be null');
    }

    /**
     * @description Tests analyzing context for list page
     */
    @isTest
    static void testAnalyzeContext_ListPage() {
        Test.startTest();

        String contextJson = '{"pageType":"listPage","objectApiName":"Contact"}';
        ContextAnalyzer.PageContext result = ContextAnalyzer.analyzeContext(contextJson);

        Test.stopTest();

        System.assertEquals('listPage', result.pageType, 'Page type should be listPage');
        System.assertEquals('Contact', result.objectApiName, 'Object should be Contact');
    }

    /**
     * @description Tests analyzing context with empty input
     */
    @isTest
    static void testAnalyzeContext_Empty() {
        Test.startTest();

        ContextAnalyzer.PageContext result = ContextAnalyzer.analyzeContext('');

        Test.stopTest();

        System.assertEquals('unknown', result.pageType, 'Page type should be unknown');
    }

    /**
     * @description Tests analyzing context with null input
     */
    @isTest
    static void testAnalyzeContext_Null() {
        Test.startTest();

        ContextAnalyzer.PageContext result = ContextAnalyzer.analyzeContext(null);

        Test.stopTest();

        System.assertEquals('unknown', result.pageType, 'Page type should be unknown');
    }

    /**
     * @description Tests getting record details for Account
     */
    @isTest
    static void testGetRecordDetails_Account() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Context Analyzer Test Account' LIMIT 1];

        Test.startTest();

        Map<String, Object> details = ContextAnalyzer.getRecordDetails(testAccount.Id, 'Account');

        Test.stopTest();

        System.assertNotEquals(null, details, 'Details should not be null');
        System.assertEquals('Context Analyzer Test Account', details.get('Name'), 'Name should match');
        System.assertEquals('555-4321', details.get('Phone'), 'Phone should match');
    }

    /**
     * @description Tests getting record details for Contact
     */
    @isTest
    static void testGetRecordDetails_Contact() {
        Contact testContact = [SELECT Id FROM Contact WHERE LastName = 'Contact0' LIMIT 1];

        Test.startTest();

        Map<String, Object> details = ContextAnalyzer.getRecordDetails(testContact.Id, 'Contact');

        Test.stopTest();

        System.assertNotEquals(null, details, 'Details should not be null');
        System.assertNotEquals(null, details.get('Email'), 'Email should be present');
    }

    /**
     * @description Tests getting record details for Opportunity
     */
    @isTest
    static void testGetRecordDetails_Opportunity() {
        Opportunity testOpp = [SELECT Id FROM Opportunity WHERE Name LIKE 'Context Test Opp%' LIMIT 1];

        Test.startTest();

        Map<String, Object> details = ContextAnalyzer.getRecordDetails(testOpp.Id, 'Opportunity');

        Test.stopTest();

        System.assertNotEquals(null, details, 'Details should not be null');
        System.assertNotEquals(null, details.get('StageName'), 'Stage should be present');
    }

    /**
     * @description Tests getting record details for Policy
     */
    @isTest
    static void testGetRecordDetails_Policy() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c WHERE Name = 'Context Test Policy' LIMIT 1];

        Test.startTest();

        Map<String, Object> details = ContextAnalyzer.getRecordDetails(testPolicy.Id, 'VRNA__Policy__c');

        Test.stopTest();

        System.assertNotEquals(null, details, 'Details should not be null');
    }

    /**
     * @description Tests getting record details for Case
     */
    @isTest
    static void testGetRecordDetails_Case() {
        Case testCase = [SELECT Id FROM Case WHERE Subject LIKE 'Context Test Case%' LIMIT 1];

        Test.startTest();

        Map<String, Object> details = ContextAnalyzer.getRecordDetails(testCase.Id, 'Case');

        Test.stopTest();

        System.assertNotEquals(null, details, 'Details should not be null');
    }

    /**
     * @description Tests getting record details with empty inputs
     */
    @isTest
    static void testGetRecordDetails_Empty() {
        Test.startTest();

        Map<String, Object> result1 = ContextAnalyzer.getRecordDetails('', 'Account');
        Map<String, Object> result2 = ContextAnalyzer.getRecordDetails(null, 'Account');
        Map<String, Object> result3 = ContextAnalyzer.getRecordDetails('001000000000000', '');

        Test.stopTest();

        System.assertEquals(0, result1.size(), 'Should return empty map');
        System.assertEquals(0, result2.size(), 'Should return empty map');
        System.assertEquals(0, result3.size(), 'Should return empty map');
    }

    /**
     * @description Tests getting record details with invalid object
     */
    @isTest
    static void testGetRecordDetails_InvalidObject() {
        Test.startTest();

        Map<String, Object> result = ContextAnalyzer.getRecordDetails('001000000000000', 'InvalidObject__c');

        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty map for invalid object');
    }

    /**
     * @description Tests getting contextual suggestions for different pages
     */
    @isTest
    static void testGetContextualSuggestions() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Context Analyzer Test Account' LIMIT 1];
        Contact testContact = [SELECT Id FROM Contact WHERE LastName = 'Contact0' LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c WHERE Name = 'Context Test Policy' LIMIT 1];
        Opportunity testOpp = [SELECT Id FROM Opportunity WHERE Name LIKE 'Context Test Opp%' LIMIT 1];

        Test.startTest();

        // Test record page - Account
        List<String> accountSuggestions = ContextAnalyzer.getContextualSuggestions(
            '{"pageType":"recordPage","objectApiName":"Account","recordId":"' + testAccount.Id + '"}'
        );
        System.assertNotEquals(0, accountSuggestions.size(), 'Should return suggestions for account');

        // Test record page - Contact
        List<String> contactSuggestions = ContextAnalyzer.getContextualSuggestions(
            '{"pageType":"recordPage","objectApiName":"Contact","recordId":"' + testContact.Id + '"}'
        );
        System.assertNotEquals(0, contactSuggestions.size(), 'Should return suggestions for contact');

        // Test record page - Policy
        List<String> policySuggestions = ContextAnalyzer.getContextualSuggestions(
            '{"pageType":"recordPage","objectApiName":"VRNA__Policy__c","recordId":"' + testPolicy.Id + '"}'
        );
        System.assertNotEquals(0, policySuggestions.size(), 'Should return suggestions for policy');

        // Test record page - Opportunity
        List<String> oppSuggestions = ContextAnalyzer.getContextualSuggestions(
            '{"pageType":"recordPage","objectApiName":"Opportunity","recordId":"' + testOpp.Id + '"}'
        );
        System.assertNotEquals(0, oppSuggestions.size(), 'Should return suggestions for opportunity');

        // Test list page
        List<String> listSuggestions = ContextAnalyzer.getContextualSuggestions(
            '{"pageType":"listPage","objectApiName":"Account"}'
        );
        System.assertNotEquals(0, listSuggestions.size(), 'Should return suggestions for list page');

        // Test home page
        List<String> homeSuggestions = ContextAnalyzer.getContextualSuggestions('{"pageType":"homePage"}');
        System.assertNotEquals(0, homeSuggestions.size(), 'Should return suggestions for home page');

        // Test unknown page
        List<String> unknownSuggestions = ContextAnalyzer.getContextualSuggestions('{"pageType":"unknownPage"}');
        System.assertNotEquals(0, unknownSuggestions.size(), 'Should return default suggestions');

        Test.stopTest();
    }

    /**
     * @description Tests getting object from record ID
     */
    @isTest
    static void testGetObjectFromRecordId() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Context Analyzer Test Account' LIMIT 1];
        Contact testContact = [SELECT Id FROM Contact WHERE LastName = 'Contact0' LIMIT 1];

        Test.startTest();

        String accountObject = ContextAnalyzer.getObjectFromRecordId(testAccount.Id);
        String contactObject = ContextAnalyzer.getObjectFromRecordId(testContact.Id);
        String nullObject = ContextAnalyzer.getObjectFromRecordId(null);
        String emptyObject = ContextAnalyzer.getObjectFromRecordId('');
        String shortObject = ContextAnalyzer.getObjectFromRecordId('001');

        Test.stopTest();

        System.assertEquals('Account', accountObject, 'Should return Account');
        System.assertEquals('Contact', contactObject, 'Should return Contact');
        System.assertEquals(null, nullObject, 'Should return null for null input');
        System.assertEquals(null, emptyObject, 'Should return null for empty input');
        System.assertEquals(null, shortObject, 'Should return null for short input');
    }

    /**
     * @description Tests getting related records for Account
     */
    @isTest
    static void testGetRelatedRecords_Account() {
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Context Analyzer Test Account' LIMIT 1];

        Test.startTest();

        Map<String, Object> relatedData = ContextAnalyzer.getRelatedRecords(testAccount.Id, 'Account');

        Test.stopTest();

        System.assertNotEquals(null, relatedData, 'Related data should not be null');
        System.assertNotEquals(null, relatedData.get('contacts'), 'Contacts should be present');
        System.assertNotEquals(null, relatedData.get('opportunities'), 'Opportunities should be present');
        System.assertNotEquals(null, relatedData.get('cases'), 'Cases should be present');

        List<Map<String, Object>> contacts = (List<Map<String, Object>>) relatedData.get('contacts');
        System.assertEquals(3, contacts.size(), 'Should have 3 contacts');
    }

    /**
     * @description Tests getting related records for Contact
     */
    @isTest
    static void testGetRelatedRecords_Contact() {
        Contact testContact = [SELECT Id FROM Contact WHERE LastName = 'Contact0' LIMIT 1];

        Test.startTest();

        Map<String, Object> relatedData = ContextAnalyzer.getRelatedRecords(testContact.Id, 'Contact');

        Test.stopTest();

        System.assertNotEquals(null, relatedData, 'Related data should not be null');
        System.assertNotEquals(null, relatedData.get('cases'), 'Cases should be present');
        System.assertNotEquals(null, relatedData.get('opportunities'), 'Opportunities should be present');
    }

    /**
     * @description Tests getting related records for Policy
     */
    @isTest
    static void testGetRelatedRecords_Policy() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c WHERE Name = 'Context Test Policy' LIMIT 1];

        Test.startTest();

        Map<String, Object> relatedData = ContextAnalyzer.getRelatedRecords(testPolicy.Id, 'VRNA__Policy__c');

        Test.stopTest();

        System.assertNotEquals(null, relatedData, 'Related data should not be null');
        System.assertNotEquals(null, relatedData.get('account'), 'Account should be present');

        Map<String, Object> accountData = (Map<String, Object>) relatedData.get('account');
        System.assertEquals('Context Analyzer Test Account', accountData.get('name'), 'Account name should match');
    }

    /**
     * @description Tests getting related records for unsupported object
     */
    @isTest
    static void testGetRelatedRecords_Unsupported() {
        Test.startTest();

        Map<String, Object> relatedData = ContextAnalyzer.getRelatedRecords('001000000000000', 'UnsupportedObject');

        Test.stopTest();

        System.assertEquals(0, relatedData.size(), 'Should return empty map for unsupported object');
    }

    /**
     * @description Tests PageContext wrapper class
     */
    @isTest
    static void testPageContextWrapper() {
        Test.startTest();

        ContextAnalyzer.PageContext context = new ContextAnalyzer.PageContext();
        context.pageType = 'recordPage';
        context.objectApiName = 'Account';
        context.recordId = '001000000000000';
        context.recordName = 'Test Account';
        context.appName = 'Sales';

        Test.stopTest();

        System.assertEquals('recordPage', context.pageType, 'Page type should be set');
        System.assertEquals('Account', context.objectApiName, 'Object should be set');
        System.assertNotEquals(null, context.recordData, 'Record data should not be null');
        System.assertNotEquals(null, context.availableActions, 'Available actions should not be null');
    }
}
