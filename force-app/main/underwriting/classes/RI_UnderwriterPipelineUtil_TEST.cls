/**
 * @description       : Test class for RI_UnderwriterPipelineUtil
 * @author            : Renegade Insurance
 * @group             : Underwriting
 * @last modified on  : 2024-01-01
 * @last modified by  : Renegade Insurance
 */
@isTest
private class RI_UnderwriterPipelineUtil_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test NAICS code
        Business_NAICS_Code__c naicsCode = new Business_NAICS_Code__c(Industry_Title__c = 'Test Industry');
        insert naicsCode;

        // Create test account
        Account testAccount = new Account(Name = 'Test Account', Business_NAICS_Code__c = naicsCode.Id);
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            Name = 'Test Policy',
            VRNA__Account__c = testAccount.Id,
            VRNA__Target_Premium__c = 1000.00,
            VRNA__Effective_Date__c = Date.today(),
            VRNA__Expiration_Date__c = Date.today().addYears(1),
            VRNA__Policy_Type__c = 'General Liability',
            VRNA__Policy_Issuing_State_picklist__c = 'CA'
        );
        insert testPolicy;

        // Create test user for submission
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testUser = new User(
            ProfileId = p.Id,
            LastName = 'TestUser',
            Email = 'testuser@test.com',
            Username = 'testuser@test.com' + System.currentTimeMillis(),
            CompanyName = 'TEST',
            Title = 'Test',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert testUser;

        // Create test underwriting submission
        Underwriting_Submission__c testSubmission = new Underwriting_Submission__c(
            Policy__c = testPolicy.Id,
            Status__c = 'Reviewing',
            Submission_Reason__c = 'Agent Needs Guidance',
            Submitted_By__c = testUser.Id
        );
        insert testSubmission;
    }

    @isTest
    static void testCheckFLSSuccess() {
        // Test successful FLS check
        Test.startTest();
        try {
            RI_UnderwriterPipelineUtil.checkFLS();
            // If we reach here, no exception was thrown — verify no DML occurred during FLS check
            System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during FLS check');
        } catch (AuraHandledException e) {
            System.assert(false, 'FLS check should not throw exception: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testCheckUpdateFLSSuccess() {
        // Test successful update FLS check
        Test.startTest();
        try {
            RI_UnderwriterPipelineUtil.checkUpdateFLS();
            // If we reach here, no exception was thrown — verify no DML occurred during FLS check
            System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during update FLS check');
        } catch (AuraHandledException e) {
            System.assert(false, 'Update FLS check should not throw exception: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testQuoteStatusesNullInput() {
        // Test with null input
        Test.startTest();
        List<String> result = RI_UnderwriterPipelineUtil.quoteStatuses(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty list for null input');
    }

    @isTest
    static void testQuoteStatusesEmptyList() {
        // Test with empty list
        Test.startTest();
        List<String> result = RI_UnderwriterPipelineUtil.quoteStatuses(new List<String>());
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty list for empty input');
    }

    @isTest
    static void testQuoteStatusesWithNullValues() {
        // Test with list containing null values
        List<String> input = new List<String>{ 'Status1', null, 'Status2', null, 'Status3' };

        Test.startTest();
        List<String> result = RI_UnderwriterPipelineUtil.quoteStatuses(input);
        Test.stopTest();

        System.assertEquals(3, result.size(), 'Should return 3 quoted statuses');
        System.assertEquals('\'Status1\'', result[0], 'First status should be properly quoted');
        System.assertEquals('\'Status2\'', result[1], 'Second status should be properly quoted');
        System.assertEquals('\'Status3\'', result[2], 'Third status should be properly quoted');
    }

    @isTest
    static void testQuoteStatusesWithSpecialCharacters() {
        // Test with statuses containing special characters that need escaping
        List<String> input = new List<String>{ 'Status\'With\'Quotes', 'Status"With"DoubleQuotes', 'Normal Status' };

        Test.startTest();
        List<String> result = RI_UnderwriterPipelineUtil.quoteStatuses(input);
        Test.stopTest();

        System.assertEquals(3, result.size(), 'Should return 3 quoted statuses');
        System.assertEquals('\'Status\\\'With\\\'Quotes\'', result[0], 'Should escape single quotes');
        System.assertEquals('\'Status"With"DoubleQuotes\'', result[1], 'Should handle double quotes');
        System.assertEquals('\'Normal Status\'', result[2], 'Should handle normal status');
    }

    @isTest
    static void testMapResultsNullInput() {
        // Test with null input
        Test.startTest();
        List<Map<String, Object>> result = RI_UnderwriterPipelineUtil.mapResults(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty list for null input');
    }

    @isTest
    static void testMapResultsEmptyList() {
        // Test with empty list
        Test.startTest();
        List<Map<String, Object>> result = RI_UnderwriterPipelineUtil.mapResults(
            new List<Underwriting_Submission__c>()
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Should return empty list for empty input');
    }

    @isTest
    static void testMapResultsWithData() {
        // Test with actual data
        List<Underwriting_Submission__c> submissions = [
            SELECT
                Id,
                Name,
                Policy__c,
                Status__c,
                Submission_Reason__c,
                Submitted_By__c,
                OwnerId,
                Policy__r.Name,
                Policy__r.VRNA__Target_Premium__c,
                Policy__r.VRNA__Effective_Date__c,
                Policy__r.VRNA__Expiration_Date__c,
                Policy__r.VRNA__Policy_Type__c,
                Policy__r.VRNA__Policy_Issuing_State_picklist__c,
                Policy__r.VRNA__Account__r.Name,
                Policy__r.VRNA__Account__r.Id,
                Policy__r.VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c,
                Submitted_By__r.Name,
                Owner.Name
            FROM Underwriting_Submission__c
            LIMIT 1
        ];

        Test.startTest();
        List<Map<String, Object>> result = RI_UnderwriterPipelineUtil.mapResults(submissions);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should return 1 mapped record');

        Map<String, Object> mappedRecord = result[0];
        System.assertEquals(submissions[0].Id, mappedRecord.get('Id'), 'Id should be mapped correctly');
        System.assertEquals(submissions[0].Name, mappedRecord.get('Name'), 'Name should be mapped correctly');
        System.assertEquals(
            submissions[0].Status__c,
            mappedRecord.get('Status__c'),
            'Status should be mapped correctly'
        );
        System.assertEquals(
            submissions[0].Policy__r.Name,
            mappedRecord.get('policyName'),
            'Policy name should be mapped correctly'
        );
        System.assertEquals(
            submissions[0].Policy__r.VRNA__Policy_Type__c,
            mappedRecord.get('lob'),
            'Policy type should be mapped correctly'
        );
        System.assertEquals(
            submissions[0].Policy__r.VRNA__Policy_Issuing_State_picklist__c,
            mappedRecord.get('riskState'),
            'Risk state should be mapped correctly'
        );
        System.assertEquals(
            submissions[0].Policy__r.VRNA__Target_Premium__c,
            mappedRecord.get('targetPremium'),
            'Target premium should be mapped correctly'
        );
        System.assertEquals(
            submissions[0].Policy__r.VRNA__Effective_Date__c,
            mappedRecord.get('Effective_Date__c'),
            'Effective date should be mapped correctly'
        );
        System.assertEquals(
            submissions[0].Policy__r.VRNA__Expiration_Date__c,
            mappedRecord.get('expirationDate'),
            'Expiration date should be mapped correctly'
        );
        System.assertEquals(
            submissions[0].Submitted_By__r.Name,
            mappedRecord.get('submitterName'),
            'Submitter name should be mapped correctly'
        );
        // Owner.Name might be null in test context, so check if it exists
        if (submissions[0].Owner.Name != null) {
            System.assertEquals(
                submissions[0].Owner.Name,
                mappedRecord.get('ownerName'),
                'Owner name should be mapped correctly'
            );
        }
        System.assertEquals(
            submissions[0].Policy__r.VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c,
            mappedRecord.get('industry'),
            'Industry should be mapped correctly'
        );
    }

    @isTest
    static void testMapResultsWithNullRelationships() {
        // Test with records that have null relationships
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Status__c = 'Reviewing',
            Submission_Reason__c = 'Agent Needs Guidance'
        );
        insert submission;

        // Query with all the fields that the utility method expects
        List<Underwriting_Submission__c> submissions = [
            SELECT
                Id,
                Name,
                Status__c,
                Policy__c,
                Submitted_By__c,
                OwnerId,
                Policy__r.Name,
                Policy__r.VRNA__Target_Premium__c,
                Policy__r.VRNA__Effective_Date__c,
                Policy__r.VRNA__Expiration_Date__c,
                Policy__r.VRNA__Policy_Type__c,
                Policy__r.VRNA__Policy_Issuing_State_picklist__c,
                Policy__r.VRNA__Account__r.Name,
                Policy__r.VRNA__Account__r.Id,
                Policy__r.VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c,
                Submitted_By__r.Name,
                Owner.Name
            FROM Underwriting_Submission__c
            WHERE Id = :submission.Id
        ];

        Test.startTest();
        List<Map<String, Object>> result = RI_UnderwriterPipelineUtil.mapResults(submissions);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should return 1 mapped record');

        Map<String, Object> mappedRecord = result[0];
        System.assertEquals(submissions[0].Id, mappedRecord.get('Id'), 'Id should be mapped correctly');
        System.assertEquals(submissions[0].Name, mappedRecord.get('Name'), 'Name should be mapped correctly');
        System.assertEquals(
            submissions[0].Status__c,
            mappedRecord.get('Status__c'),
            'Status should be mapped correctly'
        );
        System.assertEquals(
            '',
            mappedRecord.get('policyName'),
            'Policy name should be empty string for null relationship'
        );
        System.assertEquals('', mappedRecord.get('lob'), 'Policy type should be empty string for null relationship');
        System.assertEquals(
            '',
            mappedRecord.get('riskState'),
            'Risk state should be empty string for null relationship'
        );
        System.assertEquals(
            null,
            mappedRecord.get('targetPremium'),
            'Target premium should be null for null relationship'
        );
        System.assertEquals(
            null,
            mappedRecord.get('Effective_Date__c'),
            'Effective date should be null for null relationship'
        );
        System.assertEquals(
            null,
            mappedRecord.get('expirationDate'),
            'Expiration date should be null for null relationship'
        );
        System.assertEquals(
            '',
            mappedRecord.get('submitterName'),
            'Submitter name should be empty string for null relationship'
        );
        System.assertEquals(
            '',
            mappedRecord.get('ownerName'),
            'Owner name should be empty string for null relationship'
        );
        System.assertEquals('', mappedRecord.get('industry'), 'Industry should be empty string for null relationship');
    }

    @isTest
    static void testWhereClauseResultConstructor() {
        // Test the inner class constructor
        List<String> clauses = new List<String>{ 'Status__c = :status', 'Policy__c = :policyId' };
        Map<String, Object> bindVars = new Map<String, Object>{
            'status' => 'Reviewing',
            'policyId' => '0011234567890ABC'
        };

        Test.startTest();
        RI_UnderwriterPipelineUtil.WhereClauseResult result = new RI_UnderwriterPipelineUtil.WhereClauseResult(
            clauses,
            bindVars
        );
        Test.stopTest();

        System.assertEquals(clauses, result.clauses, 'Clauses should be set correctly');
        System.assertEquals(bindVars, result.bindVars, 'Bind variables should be set correctly');
        System.assertEquals(2, result.clauses.size(), 'Should have 2 clauses');
        System.assertEquals(2, result.bindVars.size(), 'Should have 2 bind variables');
    }

    @isTest
    static void testWhereClauseResultWithEmptyData() {
        // Test the inner class with empty data
        List<String> clauses = new List<String>();
        Map<String, Object> bindVars = new Map<String, Object>();

        Test.startTest();
        RI_UnderwriterPipelineUtil.WhereClauseResult result = new RI_UnderwriterPipelineUtil.WhereClauseResult(
            clauses,
            bindVars
        );
        Test.stopTest();

        System.assertEquals(clauses, result.clauses, 'Empty clauses should be set correctly');
        System.assertEquals(bindVars, result.bindVars, 'Empty bind variables should be set correctly');
        System.assertEquals(0, result.clauses.size(), 'Should have 0 clauses');
        System.assertEquals(0, result.bindVars.size(), 'Should have 0 bind variables');
    }

    @isTest
    static void testQuoteStatusesWithEmptyString() {
        // Test with empty string values
        List<String> input = new List<String>{ '', 'Status1', '   ', 'Status2' };

        Test.startTest();
        List<String> result = RI_UnderwriterPipelineUtil.quoteStatuses(input);
        Test.stopTest();

        System.assertEquals(4, result.size(), 'Should return 4 quoted statuses including empty strings');
        System.assertEquals('\'\'', result[0], 'Empty string should be properly quoted');
        System.assertEquals('\'Status1\'', result[1], 'First status should be properly quoted');
        System.assertEquals('\'   \'', result[2], 'Whitespace string should be properly quoted');
        System.assertEquals('\'Status2\'', result[3], 'Second status should be properly quoted');
    }

    @isTest
    static void testMapResultsWithMultipleRecords() {
        // Test with multiple records
        List<Underwriting_Submission__c> submissions = [
            SELECT
                Id,
                Name,
                Policy__c,
                Status__c,
                Submission_Reason__c,
                Submitted_By__c,
                OwnerId,
                Policy__r.Name,
                Policy__r.VRNA__Target_Premium__c,
                Policy__r.VRNA__Effective_Date__c,
                Policy__r.VRNA__Expiration_Date__c,
                Policy__r.VRNA__Policy_Type__c,
                Policy__r.VRNA__Policy_Issuing_State_picklist__c,
                Policy__r.VRNA__Account__r.Name,
                Policy__r.VRNA__Account__r.Id,
                Policy__r.VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c,
                Submitted_By__r.Name,
                Owner.Name
            FROM Underwriting_Submission__c
            LIMIT 5
        ];

        Test.startTest();
        List<Map<String, Object>> result = RI_UnderwriterPipelineUtil.mapResults(submissions);
        Test.stopTest();

        System.assertEquals(submissions.size(), result.size(), 'Should return same number of mapped records');

        for (Integer i = 0; i < submissions.size(); i++) {
            Map<String, Object> mappedRecord = result[i];
            Underwriting_Submission__c originalRecord = submissions[i];

            System.assertEquals(
                originalRecord.Id,
                mappedRecord.get('Id'),
                'Id should be mapped correctly for record ' + i
            );
            System.assertEquals(
                originalRecord.Name,
                mappedRecord.get('Name'),
                'Name should be mapped correctly for record ' + i
            );
            System.assertEquals(
                originalRecord.Status__c,
                mappedRecord.get('Status__c'),
                'Status should be mapped correctly for record ' + i
            );
        }
    }
}
