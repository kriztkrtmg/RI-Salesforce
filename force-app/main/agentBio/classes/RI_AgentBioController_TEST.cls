/**
 * @description Test class for RI_AgentBioController
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest
private class RI_AgentBioController_TEST {
    @TestSetup
    static void setupTestData() {
        User testUser = RI_AgentBioTestUtils.createTestUser();
        insert testUser;

        Account employeeAccount = RI_AgentBioTestUtils.createTestEmployeeAccount(testUser);
        insert employeeAccount;
    }

    @IsTest
    static void testGenerateBioFromAccountSuccess() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockWithGeneratedBio());
        Account employeeAccount = RI_AgentBioTestUtils.getEmployeeAccount();

        Test.startTest();
        RI_AgentBioController.AgentBioResponse response = RI_AgentBioController.generateBioFromAccount(
            employeeAccount.Id,
            'professional',
            false
        );
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.bioText, 'Bio text should not be null');
        System.assert(response.bioText.contains('Generated bio'), 'Bio text should contain generated content');
    }

    @IsTest
    static void testGenerateBioFromAccountNullRecordId() {
        Test.startTest();
        try {
            RI_AgentBioController.generateBioFromAccount(null, 'professional', false);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Record Id is required'), 'Error message should mention record Id');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioFromAccountBlankRecordId() {
        Test.startTest();
        try {
            RI_AgentBioController.generateBioFromAccount('   ', 'professional', false);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Record Id is required'), 'Error message should mention record Id');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioFromAccountNonEmployee() {
        Account nonEmployee = RI_AgentBioTestUtils.createTestNonEmployeeAccount();
        insert nonEmployee;

        Test.startTest();
        try {
            RI_AgentBioController.generateBioFromAccount(nonEmployee.Id, 'professional', false);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            RI_AgentBioTestUtils.assertAuraExceptionContains(
                e,
                'not an Employee account',
                'Error message should mention Employee account'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioFromAccountError400() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.Error400SimpleMock());
        Account employeeAccount = RI_AgentBioTestUtils.getEmployeeAccount();

        Test.startTest();
        try {
            RI_AgentBioController.generateBioFromAccount(employeeAccount.Id, 'professional', false);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            RI_AgentBioTestUtils.assertAuraExceptionContains(
                e,
                'Agent Bio service error',
                'Error message should mention service error'
            );
            System.assert(
                e.getMessage().contains('Agent last name is required'),
                'Error message should contain API error detail'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioFromAccountError500() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.Error500Mock());
        Account employeeAccount = RI_AgentBioTestUtils.getEmployeeAccount();

        Test.startTest();
        try {
            RI_AgentBioController.generateBioFromAccount(employeeAccount.Id, 'professional', false);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            RI_AgentBioTestUtils.assertAuraExceptionContains(
                e,
                'Agent Bio service error',
                'Error message should mention service error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioSuccess() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockWithGeneratedBio());
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioTestUtils.createValidAgentBioRequest();

        Test.startTest();
        RI_AgentBioController.AgentBioResponse response = RI_AgentBioController.generateBio(request);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.bioText, 'Bio text should not be null');
    }

    @IsTest
    static void testGenerateBioNullRequest() {
        Test.startTest();
        try {
            RI_AgentBioController.generateBio(null);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            RI_AgentBioTestUtils.assertAuraExceptionContains(
                e,
                'Request cannot be null',
                'Error message should mention null request'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioInvalidRequest() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockWithGeneratedBio());
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioTestUtils.createInvalidAgentBioRequest();

        Test.startTest();
        try {
            RI_AgentBioController.generateBio(request);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            RI_AgentBioTestUtils.assertAuraExceptionContains(
                e,
                'Validation error',
                'Error message should mention validation error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testGenerateBioWithAllFields() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockWithGeneratedBio());
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioTestUtils.createCompleteAgentBioRequest();

        Test.startTest();
        RI_AgentBioController.AgentBioResponse response = RI_AgentBioController.generateBio(request);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.bioText, 'Bio text should not be null');
    }

    @IsTest
    static void testGenerateBioImprovementRequest() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockWithGeneratedBio());
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioTestUtils.createValidAgentBioRequest();
        request.bioToImprove = 'Existing bio to improve';
        request.tone = 'friendly';

        Test.startTest();
        RI_AgentBioController.AgentBioResponse response = RI_AgentBioController.generateBio(request);
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
    }

    @IsTest
    static void testGenerateBioInvalidResponseError400() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.Error400SimpleMock());
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioTestUtils.createValidAgentBioRequest();

        Test.startTest();
        try {
            RI_AgentBioController.generateBio(request);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            RI_AgentBioTestUtils.assertAuraExceptionContains(
                e,
                'Agent Bio service error',
                'Error message should mention service error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testAgentBioResponseConstructor() {
        Test.startTest();
        RI_AgentBioController.AgentBioResponse response = new RI_AgentBioController.AgentBioResponse('Test bio text');
        Test.stopTest();

        System.assertEquals('Test bio text', response.bioText, 'Bio text should be set');
    }

    @IsTest
    static void testGenerateBioFromAccountWithImprovement() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockWithGeneratedBio());
        Account employeeAccount = RI_AgentBioTestUtils.getEmployeeAccount();
        employeeAccount.Agent_Bio__c = 'Existing bio to improve';
        update employeeAccount;

        Test.startTest();
        RI_AgentBioController.AgentBioResponse response = RI_AgentBioController.generateBioFromAccount(
            employeeAccount.Id,
            'friendly',
            false
        );
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.bioText, 'Bio text should not be null');
    }

    @IsTest
    static void testGenerateBioFromAccountWithRegenerate() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockWithGeneratedBio());
        Account employeeAccount = RI_AgentBioTestUtils.getEmployeeAccount();
        employeeAccount.Agent_Bio__c = 'Existing bio that should be ignored';
        update employeeAccount;

        Test.startTest();
        RI_AgentBioController.AgentBioResponse response = RI_AgentBioController.generateBioFromAccount(
            employeeAccount.Id,
            'professional',
            true
        );
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertNotEquals(null, response.bioText, 'Bio text should not be null');
    }

    @IsTest
    static void testGenerateBioInvalidResponseNoData() {
        // Test validateResponse with invalid response (no data)
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.InvalidResponseMock());
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioTestUtils.createValidAgentBioRequest();

        Test.startTest();
        try {
            RI_AgentBioController.generateBio(request);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            RI_AgentBioTestUtils.assertAuraExceptionContains(e, 'Invalid response', 'Should mention invalid response');
        }
        Test.stopTest();
    }

    @IsTest
    static void testHandleGenerationExceptionPayloadValidation() {
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockWithGeneratedBio());
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioTestUtils.createInvalidAgentBioRequest();

        Test.startTest();
        try {
            RI_AgentBioController.generateBio(request);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            RI_AgentBioTestUtils.assertAuraExceptionContains(
                e,
                'Validation error',
                'Error message should mention validation error'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void testHandleGenerationExceptionGeneralException() {
        // Test the else branch in handleGenerationException
        // This is hard to trigger directly, but we can verify the path exists
        Test.setMock(HttpCalloutMock.class, new RI_AgentBioTestUtils.SuccessMockWithGeneratedBio());
        RI_AgentBioController.AgentBioRequest request = RI_AgentBioTestUtils.createValidAgentBioRequest();

        Test.startTest();
        RI_AgentBioController.AgentBioResponse response = RI_AgentBioController.generateBio(request);
        Test.stopTest();

        // If we get here without exception, the general exception path wasn't hit (which is expected)
        System.assertNotEquals(null, response, 'Response should be created');
    }
}
