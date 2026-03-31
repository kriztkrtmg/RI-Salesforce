/**
 * @description Test class for RI_SubmissionValidator
 * @author Binod Mishra
 * @group Underwriting
 * @last modified on 2025-01-27
 */
@IsTest
private class RI_SubmissionValidator_TEST {
    /**
     * @description Test validateSubmitParameters with valid parameters
     */
    @IsTest
    static void testValidateSubmitParametersSuccess() {
        // Given
        Id policyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        Id submissionId = RI_TestUtility.getFakeId(Underwriting_Submission__c.SObjectType);
        String response = 'Test response';

        // When & Then - Should not throw exception
        Test.startTest();
        try {
            RI_SubmissionValidator.validateSubmitParameters(policyId, submissionId, response);
            // Validation passed — verify no DML occurred during validation
            System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during parameter validation');
        } catch (Exception e) {
            System.assert(false, 'Should not throw exception with valid parameters: ' + e.getMessage());
        }
        Test.stopTest();
    }

    /**
     * @description Test validateSubmitParameters with null policy ID
     */
    @IsTest
    static void testValidateSubmitParametersNullPolicyId() {
        // Given
        Id submissionId = RI_TestUtility.getFakeId(Underwriting_Submission__c.SObjectType);
        String response = 'Test response';

        // When & Then
        Test.startTest();
        try {
            RI_SubmissionValidator.validateSubmitParameters(null, submissionId, response);
            System.assert(false, 'Should throw exception with null policy ID');
        } catch (RI_SubmitToUnderwriterException e) {
            System.assert(
                e.getMessage().contains('Policy ID'),
                'Should contain Policy ID in error message: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    /**
     * @description Test validateSubmitParameters with null submission ID
     */
    @IsTest
    static void testValidateSubmitParametersNullSubmissionId() {
        // Given
        Id policyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        String response = 'Test response';

        // When & Then
        Test.startTest();
        try {
            RI_SubmissionValidator.validateSubmitParameters(policyId, null, response);
            System.assert(false, 'Should throw exception with null submission ID');
        } catch (RI_SubmitToUnderwriterException e) {
            System.assert(
                e.getMessage().contains('Submission ID'),
                'Should contain Submission ID in error message: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    /**
     * @description Test validateSubmitParameters with blank response
     */
    @IsTest
    static void testValidateSubmitParametersBlankResponse() {
        // Given
        Id policyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        Id submissionId = RI_TestUtility.getFakeId(Underwriting_Submission__c.SObjectType);

        // When & Then
        Test.startTest();
        try {
            RI_SubmissionValidator.validateSubmitParameters(policyId, submissionId, '');
            System.assert(false, 'Should throw exception with blank response');
        } catch (RI_SubmitToUnderwriterException e) {
            System.assert(
                e.getMessage().contains('Response'),
                'Should contain Response in error message: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    /**
     * @description Test validateSubmitParameters with null response
     */
    @IsTest
    static void testValidateSubmitParametersNullResponse() {
        // Given
        Id policyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        Id submissionId = RI_TestUtility.getFakeId(Underwriting_Submission__c.SObjectType);

        // When & Then
        Test.startTest();
        try {
            RI_SubmissionValidator.validateSubmitParameters(policyId, submissionId, null);
            System.assert(false, 'Should throw exception with null response');
        } catch (RI_SubmitToUnderwriterException e) {
            System.assert(
                e.getMessage().contains('Response'),
                'Should contain Response in error message: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    /**
     * @description Test validateUpdateParameters with valid parameters
     */
    @IsTest
    static void testValidateUpdateParametersSuccess() {
        // Given
        Id submissionId = RI_TestUtility.getFakeId(Underwriting_Submission__c.SObjectType);
        String response = 'Test response';

        // When & Then - Should not throw exception
        Test.startTest();
        try {
            RI_SubmissionValidator.validateUpdateParameters(submissionId, response);
            // Validation passed — verify no DML occurred during validation
            System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during parameter validation');
        } catch (Exception e) {
            System.assert(false, 'Should not throw exception with valid parameters: ' + e.getMessage());
        }
        Test.stopTest();
    }

    /**
     * @description Test validateUpdateParameters with null submission ID
     */
    @IsTest
    static void testValidateUpdateParametersNullSubmissionId() {
        // Given
        String response = 'Test response';

        // When & Then
        Test.startTest();
        try {
            RI_SubmissionValidator.validateUpdateParameters(null, response);
            System.assert(false, 'Should throw exception with null submission ID');
        } catch (RI_SubmitToUnderwriterException e) {
            System.assert(
                e.getMessage().contains('Submission ID'),
                'Should contain Submission ID in error message: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    /**
     * @description Test validateUpdateParameters with blank response
     */
    @IsTest
    static void testValidateUpdateParametersBlankResponse() {
        // Given
        Id submissionId = RI_TestUtility.getFakeId(Underwriting_Submission__c.SObjectType);

        // When & Then
        Test.startTest();
        try {
            RI_SubmissionValidator.validateUpdateParameters(submissionId, '');
            System.assert(false, 'Should throw exception with blank response');
        } catch (RI_SubmitToUnderwriterException e) {
            System.assert(
                e.getMessage().contains('Response'),
                'Should contain Response in error message: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    /**
     * @description Test validateRiskLocationParameters with valid submission ID
     */
    @IsTest
    static void testValidateRiskLocationParametersSuccess() {
        // Given
        Id submissionId = RI_TestUtility.getFakeId(Underwriting_Submission__c.SObjectType);

        // When & Then - Should not throw exception
        Test.startTest();
        try {
            RI_SubmissionValidator.validateRiskLocationParameters(submissionId);
            // Validation passed — verify no DML occurred during validation
            System.assertEquals(
                0,
                Limits.getDmlStatements(),
                'No DML should occur during risk location parameter validation'
            );
        } catch (Exception e) {
            System.assert(false, 'Should not throw exception with valid submission ID: ' + e.getMessage());
        }
        Test.stopTest();
    }

    /**
     * @description Test validateRiskLocationParameters with null submission ID
     */
    @IsTest
    static void testValidateRiskLocationParametersNullSubmissionId() {
        // When & Then
        Test.startTest();
        try {
            RI_SubmissionValidator.validateRiskLocationParameters(null);
            System.assert(false, 'Should throw exception with null submission ID');
        } catch (RI_SubmitToUnderwriterException e) {
            System.assert(
                e.getMessage().contains('Submission ID'),
                'Should contain Submission ID in error message: ' + e.getMessage()
            );
        }
        Test.stopTest();
    }

    /**
     * @description Test validateSubmitParameters with multiple missing parameters
     */
    @IsTest
    static void testValidateSubmitParametersMultipleMissing() {
        // When & Then
        Test.startTest();
        try {
            RI_SubmissionValidator.validateSubmitParameters(null, null, '');
            System.assert(false, 'Should throw exception with multiple missing parameters');
        } catch (RI_SubmitToUnderwriterException e) {
            System.assert(e.getMessage().contains('Policy ID'), 'Should contain Policy ID in error message');
            System.assert(e.getMessage().contains('Submission ID'), 'Should contain Submission ID in error message');
            System.assert(e.getMessage().contains('Response'), 'Should contain Response in error message');
        }
        Test.stopTest();
    }

    /**
     * @description Test validateUpdateParameters with multiple missing parameters
     */
    @IsTest
    static void testValidateUpdateParametersMultipleMissing() {
        // When & Then
        Test.startTest();
        try {
            RI_SubmissionValidator.validateUpdateParameters(null, '');
            System.assert(false, 'Should throw exception with multiple missing parameters');
        } catch (RI_SubmitToUnderwriterException e) {
            System.assert(e.getMessage().contains('Submission ID'), 'Should contain Submission ID in error message');
            System.assert(e.getMessage().contains('Response'), 'Should contain Response in error message');
        }
        Test.stopTest();
    }
}
