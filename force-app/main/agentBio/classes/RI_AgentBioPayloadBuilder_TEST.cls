/**
 * @description Test class for RI_AgentBioPayloadBuilder
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest
private class RI_AgentBioPayloadBuilder_TEST {
    @IsTest
    static void testDefaultConstructor() {
        Test.startTest();
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        Test.stopTest();

        System.assertNotEquals(null, builder, 'Builder should be created');
    }

    @IsTest
    static void testBuildWithAllFields() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John')
            .withLastName('Doe')
            .withCity('Atlanta')
            .withState('GA')
            .withExperienceYears(10)
            .withSpecializations(new List<String>{ 'Auto', 'Home' })
            .withLicensedStates(new List<String>{ 'GA', 'FL' })
            .withAgencyName('Test Agency')
            .withCertifications(new List<String>{ 'CPCU' })
            .withCommunityInvolvement('Volunteer')
            .withApproach('Client-focused')
            .withTargetMarket('Small business')
            .withLeadGenerationStrategy('Referrals')
            .withWhatMakesYouGreat('Experience')
            .withMarketingNiche('Commercial')
            .withBioToImprove('Existing bio')
            .withTone('professional');

        Test.startTest();
        RI_AgentBioPayload payload = builder.build();
        Test.stopTest();

        System.assertNotEquals(null, payload, 'Payload should be created');
        System.assertEquals('John', payload.firstName, 'First name should match');
        System.assertEquals('Doe', payload.lastName, 'Last name should match');
        System.assertEquals('Atlanta', payload.city, 'City should match');
        System.assertEquals(10, payload.experienceYears, 'Experience years should match');
        System.assertEquals(2, payload.specializations.size(), 'Specializations size should match');
    }

    @IsTest
    static void testBuildWithValidationSuccess() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John').withLastName('Doe');

        Test.startTest();
        RI_AgentBioPayload payload = builder.buildWithValidation();
        Test.stopTest();

        System.assertNotEquals(null, payload, 'Payload should be created');
        System.assertEquals(true, payload.isValid(), 'Payload should be valid');
    }

    @IsTest
    static void testBuildWithValidationFailure() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John'); // Missing lastName

        Test.startTest();
        try {
            builder.buildWithValidation();
            System.assert(false, 'Should have thrown PayloadValidationException');
        } catch (RI_AgentBioPayloadBuilder.PayloadValidationException e) {
            System.assert(
                e.getMessage().contains('Agent last name is required'),
                'Error message should mention last name'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testBuildWithoutValidation() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John'); // Missing lastName

        Test.startTest();
        RI_AgentBioPayload payload = builder.build();
        Test.stopTest();

        System.assertNotEquals(null, payload, 'Payload should be created even without validation');
        System.assertEquals(false, payload.isValid(), 'Payload should be invalid');
    }

    @IsTest
    static void testReset() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John').withLastName('Doe').withCity('Atlanta');

        Test.startTest();
        builder.reset();
        RI_AgentBioPayload payload = builder.build();
        Test.stopTest();

        System.assertEquals(null, payload.firstName, 'FirstName should be null after reset');
        System.assertEquals(null, payload.lastName, 'LastName should be null after reset');
        System.assertEquals(null, payload.city, 'City should be null after reset');
    }

    @IsTest
    static void testWithSpecializationsNull() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John').withLastName('Doe').withSpecializations(null);

        Test.startTest();
        RI_AgentBioPayload payload = builder.build();
        Test.stopTest();

        System.assertEquals(null, payload.specializations, 'Specializations should be null');
    }

    @IsTest
    static void testWithSpecializationsDefensiveCopy() {
        List<String> original = new List<String>{ 'Auto', 'Home' };
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John').withLastName('Doe').withSpecializations(original);

        original.add('Life'); // Modify original list

        Test.startTest();
        RI_AgentBioPayload payload = builder.build();
        Test.stopTest();

        System.assertEquals(
            2,
            payload.specializations.size(),
            'Should have defensive copy, not affected by original modification'
        );
    }

    @IsTest
    static void testWithLicensedStatesNull() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John').withLastName('Doe').withLicensedStates(null);

        Test.startTest();
        RI_AgentBioPayload payload = builder.build();
        Test.stopTest();

        System.assertEquals(null, payload.licensedStates, 'LicensedStates should be null');
    }

    @IsTest
    static void testWithCertificationsNull() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John').withLastName('Doe').withCertifications(null);

        Test.startTest();
        RI_AgentBioPayload payload = builder.build();
        Test.stopTest();

        System.assertEquals(null, payload.certifications, 'Certifications should be null');
    }

    @IsTest
    static void testFluentChaining() {
        Test.startTest();
        RI_AgentBioPayload payload = new RI_AgentBioPayloadBuilder()
            .withFirstName('John')
            .withLastName('Doe')
            .withCity('Atlanta')
            .withState('GA')
            .withTone('professional')
            .build();
        Test.stopTest();

        System.assertEquals('John', payload.firstName, 'First name should match');
        System.assertEquals('Doe', payload.lastName, 'Last name should match');
        System.assertEquals('Atlanta', payload.city, 'City should match');
        System.assertEquals('GA', payload.state, 'State should match');
        System.assertEquals('professional', payload.tone, 'Tone should match');
    }

    @IsTest
    static void testAllWithMethods() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();

        Test.startTest();
        builder.withFirstName('John')
            .withLastName('Doe')
            .withCity('City')
            .withState('ST')
            .withExperienceYears(5)
            .withSpecializations(new List<String>{ 'Auto' })
            .withLicensedStates(new List<String>{ 'GA' })
            .withAgencyName('Agency')
            .withCertifications(new List<String>{ 'CPCU' })
            .withCommunityInvolvement('Community')
            .withApproach('Approach')
            .withTargetMarket('Market')
            .withLeadGenerationStrategy('Strategy')
            .withWhatMakesYouGreat('Great')
            .withMarketingNiche('Niche')
            .withBioToImprove('Bio')
            .withTone('tone');
        RI_AgentBioPayload payload = builder.build();
        Test.stopTest();

        System.assertEquals('John', payload.firstName, 'First name should match');
        System.assertEquals('Doe', payload.lastName, 'Last name should match');
        System.assertEquals('City', payload.city, 'City should match');
        System.assertEquals('ST', payload.state, 'State should match');
        System.assertEquals(5, payload.experienceYears, 'Experience years should match');
        System.assertEquals('Agency', payload.agencyName, 'Agency name should match');
        System.assertEquals('Community', payload.communityInvolvement, 'Community involvement should match');
        System.assertEquals('Approach', payload.approach, 'Approach should match');
        System.assertEquals('Market', payload.targetMarket, 'Target market should match');
        System.assertEquals('Strategy', payload.leadGenerationStrategy, 'Lead generation strategy should match');
        System.assertEquals('Great', payload.whatMakesYouGreat, 'What makes you great should match');
        System.assertEquals('Niche', payload.marketingNiche, 'Marketing niche should match');
        System.assertEquals('Bio', payload.bioToImprove, 'Bio to improve should match');
        System.assertEquals('tone', payload.tone, 'Tone should match');
    }

    @IsTest
    static void testResetChaining() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        builder.withFirstName('John').withLastName('Doe');

        Test.startTest();
        RI_AgentBioPayloadBuilder resetBuilder = builder.reset();
        Test.stopTest();

        System.assertEquals(builder, resetBuilder, 'Reset should return builder for chaining');
    }

    @IsTest
    static void testBuildWithValidationMultipleErrors() {
        RI_AgentBioPayloadBuilder builder = new RI_AgentBioPayloadBuilder();
        // Missing both firstName and lastName

        Test.startTest();
        try {
            builder.buildWithValidation();
            System.assert(false, 'Should have thrown PayloadValidationException');
        } catch (RI_AgentBioPayloadBuilder.PayloadValidationException e) {
            System.assert(e.getMessage().contains('Agent first name is required'), 'Should contain first name error');
            System.assert(e.getMessage().contains('Agent last name is required'), 'Should contain last name error');
        }
        Test.stopTest();
    }

    @IsTest
    static void testPayloadValidationException() {
        Test.startTest();
        RI_AgentBioPayloadBuilder.PayloadValidationException ex = new RI_AgentBioPayloadBuilder.PayloadValidationException(
            'Test validation error'
        );
        Test.stopTest();

        System.assertNotEquals(null, ex, 'Exception should be created');
        System.assertEquals('Test validation error', ex.getMessage(), 'Exception message should match');
    }
}
