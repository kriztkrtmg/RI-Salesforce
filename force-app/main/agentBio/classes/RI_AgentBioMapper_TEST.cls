/**
 * @description Test class for RI_AgentBioMapper
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest
private class RI_AgentBioMapper_TEST {
    @IsTest
    static void testToAgentBioRequestWithAllFields() {
        Account account = RI_AgentBioTestUtils.createTestAccount();

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertNotEquals(null, request, 'Request should be created');
        System.assertEquals('John', request.firstName, 'First name should match');
        System.assertEquals('Doe', request.lastName, 'Last name should match');
        System.assertEquals('Atlanta', request.city, 'City should match');
        System.assertEquals('GA', request.state, 'State should match');
        System.assertEquals(10, request.experienceYears, 'Experience years should match');
        System.assertEquals(2, request.specializations.size(), 'Specializations size should match');
        System.assertEquals(2, request.licensedStates.size(), 'Licensed states size should match');
        System.assertEquals('Test Agency', request.agencyName, 'Agency name should match');
        System.assertEquals(2, request.certifications.size(), 'Certifications size should match');
        System.assertEquals('Volunteer', request.communityInvolvement, 'Community involvement should match');
        System.assertEquals('Client-focused', request.approach, 'Approach should match');
        System.assertEquals('Small business', request.targetMarket, 'Target market should match');
        System.assertEquals('Referrals', request.leadGenerationStrategy, 'Lead generation strategy should match');
        System.assertEquals('Experience', request.whatMakesYouGreat, 'What makes you great should match');
        System.assertEquals('Commercial', request.marketingNiche, 'Marketing niche should match');
        System.assertEquals('Existing bio', request.bioToImprove, 'Bio to improve should match');
        System.assertEquals('professional', request.tone, 'Tone should match');
    }

    @IsTest
    static void testToAgentBioRequestWithNullFields() {
        Id employeeRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();
        Account account = new Account();
        account.RecordTypeId = employeeRecordTypeId;
        account.VRNA__First_Name__c = 'John';
        account.VRNA__Last_Name__c = 'Doe';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'friendly');
        Test.stopTest();

        System.assertEquals('John', request.firstName, 'First name should match');
        System.assertEquals('Doe', request.lastName, 'Last name should match');
        System.assertEquals(null, request.city, 'City should be null');
        System.assertEquals(null, request.state, 'State should be null');
        System.assertEquals(null, request.experienceYears, 'Experience years should be null');
        System.assertEquals(null, request.specializations, 'Specializations should be null');
        System.assertEquals(null, request.licensedStates, 'Licensed states should be null');
        System.assertEquals('friendly', request.tone, 'Tone should match');
    }

    @IsTest
    static void testStateFallback() {
        Id employeeRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();
        Account account = new Account();
        account.RecordTypeId = employeeRecordTypeId;
        account.VRNA__First_Name__c = 'John';
        account.VRNA__Last_Name__c = 'Doe';
        account.State_of_Residence__c = 'FL'; // No BillingState

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals('FL', request.state, 'State should use State_of_Residence__c as fallback');
    }

    @IsTest
    static void testParseMultiSelect() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.VRNA__Target_LOBs__c = 'Auto;Home;Life';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(3, request.specializations.size(), 'Should parse semicolon-separated values');
        System.assert(request.specializations.contains('Auto'), 'Auto should be in specializations');
        System.assert(request.specializations.contains('Home'), 'Home should be in specializations');
        System.assert(request.specializations.contains('Life'), 'Life should be in specializations');
    }

    @IsTest
    static void testParseLicensedStatesCommaSeparated() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.License_outside_your_resident_state__c = 'FL, TX, CA';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(3, request.licensedStates.size(), 'Licensed states size should match');
        System.assert(request.licensedStates.contains('FL'), 'FL should be in licensed states');
        System.assert(request.licensedStates.contains('TX'), 'TX should be in licensed states');
        System.assert(request.licensedStates.contains('CA'), 'CA should be in licensed states');
    }

    @IsTest
    static void testParseLicensedStatesNA() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.License_outside_your_resident_state__c = 'NA';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(null, request.licensedStates, 'Licensed states should be null for NA');
    }

    @IsTest
    static void testParseLicensedStatesNAN() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.License_outside_your_resident_state__c = 'N/A';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(null, request.licensedStates, 'Licensed states should be null for N/A');
    }

    @IsTest
    static void testParseCertificationsNewline() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.Certifications__c = 'CPCU\nCIC\nARM';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(3, request.certifications.size(), 'Certifications size should match');
        System.assert(request.certifications.contains('CPCU'), 'CPCU should be in certifications');
        System.assert(request.certifications.contains('CIC'), 'CIC should be in certifications');
        System.assert(request.certifications.contains('ARM'), 'ARM should be in certifications');
    }

    @IsTest
    static void testParseCertificationsSemicolon() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.Certifications__c = 'CPCU;CIC';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(2, request.certifications.size(), 'Certifications size should match');
    }

    @IsTest
    static void testBioToImproveNullIfBlank() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.Agent_Bio__c = '   '; // Blank

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(null, request.bioToImprove, 'Bio to improve should be null for blank bio');
    }

    @IsTest
    static void testExperienceYearsConversion() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.Years_In_Industry__c = 15.7;

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(15, request.experienceYears, 'Experience years should convert Decimal to Integer');
    }

    @IsTest
    static void testExperienceYearsNull() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.Years_In_Industry__c = null;

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(null, request.experienceYears, 'Should be null when Years_In_Industry__c is null');
    }

    @IsTest
    static void testParseWithWhitespace() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.VRNA__Target_LOBs__c = ' Auto ; Home ; Life ';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(3, request.specializations.size(), 'Specializations size should match');
        System.assert(
            request.specializations.contains('Auto'),
            'Auto should be in specializations and trim whitespace'
        );
        System.assert(
            request.specializations.contains('Home'),
            'Home should be in specializations and trim whitespace'
        );
        System.assert(
            request.specializations.contains('Life'),
            'Life should be in specializations and trim whitespace'
        );
    }

    @IsTest
    static void testParseEmptyList() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.VRNA__Target_LOBs__c = ';;'; // Only separators

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(null, request.specializations, 'Specializations should be null for empty list');
    }

    @IsTest
    static void testParseLicensedStatesWithWhitespace() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.License_outside_your_resident_state__c = ' FL , TX , CA ';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(3, request.licensedStates.size(), 'Licensed states size should match');
        System.assert(request.licensedStates.contains('FL'), 'FL should be in licensed states and trim whitespace');
        System.assert(request.licensedStates.contains('TX'), 'TX should be in licensed states and trim whitespace');
        System.assert(request.licensedStates.contains('CA'), 'CA should be in licensed states and trim whitespace');
    }

    @IsTest
    static void testParseCertificationsWithWhitespace() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.Certifications__c = ' CPCU \n CIC \n ARM ';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals(3, request.certifications.size(), 'Certifications size should match');
        System.assert(request.certifications.contains('CPCU'), 'CPCU should be in certifications and trim whitespace');
    }

    @IsTest
    static void testBillingStateTakesPrecedence() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.BillingState = 'GA';
        account.State_of_Residence__c = 'FL';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals('GA', request.state, 'State should use BillingState when both are present');
    }

    @IsTest
    static void testBioToImproveWithContent() {
        Account account = RI_AgentBioTestUtils.createTestAccount();
        account.Agent_Bio__c = 'Existing bio content';

        Test.startTest();
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioMapper.toAgentBioRequest(account, 'professional');
        Test.stopTest();

        System.assertEquals('Existing bio content', request.bioToImprove, 'Should preserve bio content');
    }
}
