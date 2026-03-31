/**
 * @description Test class for RI_WholesaleMapperUtil
 * @author Sankalpa KC
 * @date 2025
 */
@IsTest
private class RI_WholesaleMapperUtil_TEST {
    /**
     * @description Setup test data for all test methods
     */
    @TestSetup
    static void setupTestData() {
        RI_TestUtility.createAdminUser();
    }

    /**
     * @description Gets the test user created in @TestSetup
     * @return User The test user
     */
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Test safe conversion methods (safeToDate, safeToInteger, safeToDecimal) with various inputs
     */
    @IsTest
    static void testSafeConversionMethods() {
        User adminUser = getTestUser();
        System.runAs(adminUser) {
            Test.startTest();

            // Test safeToDate
            Date validDate = RI_WholesaleMapperUtil.safeToDate('2025-01-15');
            Date nullDate = RI_WholesaleMapperUtil.safeToDate(null);
            Date emptyDate = RI_WholesaleMapperUtil.safeToDate('');
            Date blankDate = RI_WholesaleMapperUtil.safeToDate('   ');
            Date invalidDate = RI_WholesaleMapperUtil.safeToDate('invalid-date');

            // Test safeToInteger
            Integer validInt = RI_WholesaleMapperUtil.safeToInteger('25');
            Integer nullInt = RI_WholesaleMapperUtil.safeToInteger(null);
            Integer emptyInt = RI_WholesaleMapperUtil.safeToInteger('');
            Integer invalidInt = RI_WholesaleMapperUtil.safeToInteger('not-a-number');

            // Test safeToDecimal
            Decimal validDecimal = RI_WholesaleMapperUtil.safeToDecimal('2500000.50');
            Decimal integerDecimal = RI_WholesaleMapperUtil.safeToDecimal('2500000');
            Decimal nullDecimal = RI_WholesaleMapperUtil.safeToDecimal(null);
            Decimal emptyDecimal = RI_WholesaleMapperUtil.safeToDecimal('');
            Decimal invalidDecimal = RI_WholesaleMapperUtil.safeToDecimal('not-a-number');

            Test.stopTest();

            // Assertions for safeToDate
            System.assertEquals(Date.valueOf('2025-01-15'), validDate, 'Valid date should match');
            System.assertEquals(null, nullDate, 'Null should return null');
            System.assertEquals(null, emptyDate, 'Empty string should return null');
            System.assertEquals(null, blankDate, 'Blank string should return null');
            System.assertEquals(null, invalidDate, 'Invalid format should return null');

            // Assertions for safeToInteger
            System.assertEquals(25, validInt, 'Valid integer should match');
            System.assertEquals(null, nullInt, 'Null should return null');
            System.assertEquals(null, emptyInt, 'Empty string should return null');
            System.assertEquals(null, invalidInt, 'Invalid format should return null');

            // Assertions for safeToDecimal
            System.assertEquals(2500000.50, validDecimal, 'Valid decimal should match');
            System.assertEquals(2500000, integerDecimal, 'Integer string should convert to decimal');
            System.assertEquals(null, nullDecimal, 'Null should return null');
            System.assertEquals(null, emptyDecimal, 'Empty string should return null');
            System.assertEquals(null, invalidDecimal, 'Invalid format should return null');
        }
    }

    /**
     * @description Test validateRequiredPolicyFields with valid and invalid inputs
     */
    @IsTest
    static void testValidateRequiredPolicyFields() {
        User adminUser = getTestUser();
        System.runAs(adminUser) {
            // Test valid policy
            RI_WholesaleDTO.Policy validPolicy = new RI_WholesaleDTO.Policy();
            validPolicy.policyId = 'POL-001';
            validPolicy.policyType = 'Worker\'s Compensation';
            validPolicy.firstNamedInsured = 'Test Insured';
            validPolicy.policyDepartment = 'Commercial';
            validPolicy.effectiveDate = '2025-01-01';
            RI_WholesaleDTO.Agency validAgency = new RI_WholesaleDTO.Agency();
            validAgency.agencyName = 'Test Agency';
            validAgency.branchName = 'Test Branch';
            validPolicy.agency = validAgency;

            Test.startTest();
            try {
                RI_WholesaleValidator.validateRequiredPolicyFields(validPolicy);
                // Validation passed — verify no DML occurred during validation
                System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during policy field validation');
            } catch (Exception e) {
                System.assert(false, 'Valid policy should not throw exception: ' + e.getMessage());
            }

            // Test null policy
            try {
                RI_WholesaleValidator.validateRequiredPolicyFields(null);
                System.assert(false, 'Null policy should throw exception');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('Policy DTO cannot be null'), 'Should mention null policy');
            }

            // Test missing policyId
            RI_WholesaleDTO.Policy missingPolicyId = validPolicy.clone();
            missingPolicyId.policyId = null;
            try {
                RI_WholesaleValidator.validateRequiredPolicyFields(missingPolicyId);
                System.assert(false, 'Missing policyId should throw exception');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('policyId'), 'Should mention policyId');
            }

            // Test missing agency
            RI_WholesaleDTO.Policy missingAgency = validPolicy.clone();
            missingAgency.agency = null;
            try {
                RI_WholesaleValidator.validateRequiredPolicyFields(missingAgency);
                System.assert(false, 'Missing agency should throw exception');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('agency'), 'Should mention agency');
            }

            // Test invalid effectiveDate
            RI_WholesaleDTO.Policy invalidDate = validPolicy.clone();
            invalidDate.effectiveDate = 'invalid-date';
            try {
                RI_WholesaleValidator.validateRequiredPolicyFields(invalidDate);
                System.assert(false, 'Invalid date should throw exception');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('effectiveDate'), 'Should mention effectiveDate');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test validateRequiredCommercialInsuredFields with valid and invalid inputs
     */
    @IsTest
    static void testValidateRequiredCommercialInsuredFields() {
        User adminUser = getTestUser();
        System.runAs(adminUser) {
            // Test valid insured
            RI_WholesaleDTO.CommercialInsured validInsured = new RI_WholesaleDTO.CommercialInsured();
            validInsured.insuredId = 'comm-001';
            validInsured.businessName = 'Test Business';
            validInsured.fein = '12-3456789';
            validInsured.entityType = 'LLC';

            Test.startTest();
            try {
                RI_WholesaleValidator.validateRequiredCommercialInsuredFields(validInsured);
                // Validation passed — verify no DML occurred during validation
                System.assertEquals(
                    0,
                    Limits.getDmlStatements(),
                    'No DML should occur during commercial insured field validation'
                );
            } catch (Exception e) {
                System.assert(false, 'Valid insured should not throw exception: ' + e.getMessage());
            }

            // Test null insured
            try {
                RI_WholesaleValidator.validateRequiredCommercialInsuredFields(null);
                System.assert(false, 'Null insured should throw exception');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('CommercialInsured DTO cannot be null'), 'Should mention null');
            }

            // Test missing insuredId
            RI_WholesaleDTO.CommercialInsured missingInsuredId = new RI_WholesaleDTO.CommercialInsured();
            missingInsuredId.insuredId = null;
            missingInsuredId.businessName = 'Test Business';
            missingInsuredId.fein = '12-3456789';
            missingInsuredId.entityType = 'LLC';
            try {
                RI_WholesaleValidator.validateRequiredCommercialInsuredFields(missingInsuredId);
                System.assert(false, 'Missing insuredId should throw exception');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('insuredId'), 'Should mention insuredId');
            }

            // Test missing businessName
            RI_WholesaleDTO.CommercialInsured missingBusinessName = new RI_WholesaleDTO.CommercialInsured();
            missingBusinessName.insuredId = 'comm-001';
            missingBusinessName.businessName = null;
            missingBusinessName.fein = '12-3456789';
            missingBusinessName.entityType = 'LLC';
            try {
                RI_WholesaleValidator.validateRequiredCommercialInsuredFields(missingBusinessName);
                System.assert(false, 'Missing businessName should throw exception');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('businessName'), 'Should mention businessName');
            }

            // Test multiple missing fields
            RI_WholesaleDTO.CommercialInsured multipleMissing = new RI_WholesaleDTO.CommercialInsured();
            multipleMissing.insuredId = null;
            multipleMissing.businessName = null;
            multipleMissing.fein = '12-3456789';
            multipleMissing.entityType = 'LLC';
            try {
                RI_WholesaleValidator.validateRequiredCommercialInsuredFields(multipleMissing);
                System.assert(false, 'Multiple missing fields should throw exception');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('insuredId'), 'Should mention insuredId');
                System.assert(e.getMessage().contains('businessName'), 'Should mention businessName');
            }
            Test.stopTest();
        }
    }
}
