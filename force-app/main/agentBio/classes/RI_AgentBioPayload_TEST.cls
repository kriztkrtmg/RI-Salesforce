/**
 * @description Test class for RI_AgentBioPayload
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest
private class RI_AgentBioPayload_TEST {
    @IsTest
    static void testDefaultConstructor() {
        Test.startTest();
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        Test.stopTest();

        System.assertNotEquals(null, payload, 'Payload should be created');
    }

    @IsTest
    static void testValidateSuccess() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = 'John';
        payload.lastName = 'Doe';

        Test.startTest();
        List<String> errors = payload.validate();
        Boolean isValid = payload.isValid();
        Test.stopTest();

        System.assertEquals(0, errors.size(), 'Should have no validation errors');
        System.assertEquals(true, isValid, 'Payload should be valid');
    }

    @IsTest
    static void testValidateMissingFirstName() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.lastName = 'Doe';

        Test.startTest();
        List<String> errors = payload.validate();
        Boolean isValid = payload.isValid();
        Test.stopTest();

        System.assertEquals(1, errors.size(), 'Should have one validation error');
        System.assertEquals('Agent first name is required', errors[0], 'Error message should match');
        System.assertEquals(false, isValid, 'Payload should be invalid');
    }

    @IsTest
    static void testValidateMissingLastName() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = 'John';

        Test.startTest();
        List<String> errors = payload.validate();
        Boolean isValid = payload.isValid();
        Test.stopTest();

        System.assertEquals(1, errors.size(), 'Should have one validation error');
        System.assertEquals('Agent last name is required', errors[0], 'Error message should match');
        System.assertEquals(false, isValid, 'Payload should be invalid');
    }

    @IsTest
    static void testValidateMissingBothNames() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();

        Test.startTest();
        List<String> errors = payload.validate();
        Test.stopTest();

        System.assertEquals(2, errors.size(), 'Should have two validation errors');
        System.assert(errors.contains('Agent first name is required'), 'Should contain first name error');
        System.assert(errors.contains('Agent last name is required'), 'Should contain last name error');
    }

    @IsTest
    static void testValidateBlankFirstName() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = '   ';
        payload.lastName = 'Doe';

        Test.startTest();
        List<String> errors = payload.validate();
        Test.stopTest();

        System.assertEquals(1, errors.size(), 'Should have one validation error for blank first name');
    }

    @IsTest
    static void testIsImprovementRequest() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = 'John';
        payload.lastName = 'Doe';
        payload.bioToImprove = 'Existing bio text';

        Test.startTest();
        Boolean isImprovement = payload.isImprovementRequest();
        Test.stopTest();

        System.assertEquals(true, isImprovement, 'Should be an improvement request');
    }

    @IsTest
    static void testIsNotImprovementRequest() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = 'John';
        payload.lastName = 'Doe';

        Test.startTest();
        Boolean isImprovement = payload.isImprovementRequest();
        Test.stopTest();

        System.assertEquals(false, isImprovement, 'Should not be an improvement request');
    }

    @IsTest
    static void testGetFullName() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = 'John';
        payload.lastName = 'Doe';

        Test.startTest();
        String fullName = payload.getFullName();
        Test.stopTest();

        System.assertEquals('John Doe', fullName, 'Full name should match');
    }

    @IsTest
    static void testGetFullNameWithOnlyFirstName() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = 'John';

        Test.startTest();
        String fullName = payload.getFullName();
        Test.stopTest();

        System.assertEquals('John', fullName, 'Full name should be first name only');
    }

    @IsTest
    static void testGetFullNameWithOnlyLastName() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.lastName = 'Doe';

        Test.startTest();
        String fullName = payload.getFullName();
        Test.stopTest();

        System.assertEquals('Doe', fullName, 'Full name should be last name only');
    }

    @IsTest
    static void testGetFullNameWithNoNames() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();

        Test.startTest();
        String fullName = payload.getFullName();
        Test.stopTest();

        System.assertEquals('', fullName, 'Full name should be empty string');
    }

    @IsTest
    static void testAllFields() {
        RI_AgentBioPayload payload = new RI_AgentBioPayload();
        payload.firstName = 'John';
        payload.lastName = 'Doe';
        payload.city = 'Atlanta';
        payload.state = 'GA';
        payload.experienceYears = 10;
        payload.specializations = new List<String>{ 'Auto', 'Home' };
        payload.licensedStates = new List<String>{ 'GA', 'FL' };
        payload.agencyName = 'Test Agency';
        payload.certifications = new List<String>{ 'CPCU', 'CIC' };
        payload.communityInvolvement = 'Volunteer work';
        payload.approach = 'Client-focused';
        payload.targetMarket = 'Small businesses';
        payload.leadGenerationStrategy = 'Referrals';
        payload.whatMakesYouGreat = 'Experience';
        payload.marketingNiche = 'Commercial';
        payload.bioToImprove = 'Existing bio';
        payload.tone = 'professional';

        Test.startTest();
        Boolean isValid = payload.isValid();
        Test.stopTest();

        System.assertEquals(true, isValid, 'Payload with all fields should be valid');
        System.assertEquals('Atlanta', payload.city, 'City should match');
        System.assertEquals(10, payload.experienceYears, 'Experience years should match');
        System.assertEquals(2, payload.specializations.size(), 'Specializations should match');
    }
}
