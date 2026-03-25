/**
 * @description Test class for RI_AgentBioSelector
 * @author Ranjan Koirala
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_AgentBioSelector_TEST {
    @TestSetup
    static void setupTestData() {
        User testUser = RI_AgentBioTestUtils.createTestUser();
        insert testUser;

        Account employeeAccount = RI_AgentBioTestUtils.createTestEmployeeAccount(testUser);
        System.runAs(testUser) {
            insert employeeAccount;
        }

        Account nonEmployeeAccount = RI_AgentBioTestUtils.createTestNonEmployeeAccount();
        insert nonEmployeeAccount;
    }

    @IsTest
    static void testGetEmployeeAccountForBioSuccess() {
        Account employeeAccount = RI_AgentBioTestUtils.getEmployeeAccount();

        Test.startTest();
        Account result = RI_AgentBioSelector.getEmployeeAccountForBio(employeeAccount.National_Producer_Number__c);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return employee account');
        System.assertEquals(employeeAccount.Id, result.Id, 'Should return correct account');
        System.assertEquals('John', result.VRNA__First_Name__c, 'Should return correct first name');
        System.assertEquals('Doe', result.VRNA__Last_Name__c, 'Should return correct last name');
    }

    @IsTest
    static void testGetEmployeeAccountForBioNullId() {
        Test.startTest();
        Account result = RI_AgentBioSelector.getEmployeeAccountForBio(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for null Id');
    }

    @IsTest
    static void testGetEmployeeAccountForBioNonEmployee() {
        Test.startTest();
        Account result = RI_AgentBioSelector.getEmployeeAccountForBio('NONEMPLOYEENPN999');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for NPN not matching an Employee account');
    }

    @IsTest
    static void testGetEmployeeAccountForBioInvalidNpn() {
        Test.startTest();
        Account result = RI_AgentBioSelector.getEmployeeAccountForBio('INVALIDNPN999');
        Test.stopTest();

        System.assertEquals(null, result, 'Should return null for invalid NPN');
    }

    @IsTest
    static void testGetEmployeeAccountForBioWithAllFields() {
        Account employeeAccount = RI_AgentBioTestUtils.getEmployeeAccount();

        Test.startTest();
        Account result = RI_AgentBioSelector.getEmployeeAccountForBio(employeeAccount.National_Producer_Number__c);
        Test.stopTest();

        System.assertNotEquals(null, result.VRNA__First_Name__c, 'Should have first name');
        System.assertNotEquals(null, result.VRNA__Last_Name__c, 'Should have last name');
        System.assertNotEquals(null, result.Residence_Address__City__s, 'Should have residence city');
        System.assertNotEquals(null, result.Residence_Address__StateCode__s, 'Should have residence state');
        System.assertNotEquals(null, result.Years_In_Industry__c, 'Should have years in industry');
        System.assertNotEquals(null, result.Agent_Bio__c, 'Should have agent bio');
    }
}
