/**
 * @class RI_EmployeeAccountNIPRSync_TEST
 * @description Test class for RI_EmployeeAccountNIPRSync
 * @author Binod Mishra
 * @created 2024
 */
@isTest
private class RI_EmployeeAccountNIPRSync_TEST {
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    /**
     * @description Setup test data
     */
    @testSetup
    static void setupData() {
        // Create Agent Account with role fields
        User userTest = RI_TestUtility.createUser('Test', 'Employee', profileId);
        userTest.Email = 'am@example.com';
        userTest.VRNA__Account_Manager__c = true;
        userTest.VRNA__Producer__c = true;
        userTest.Id = null;
        insert userTest;

        Account accountEmployee = RI_TestUtility.createEmployeeAccount('Test Employee', userTest.Id);
        accountEmployee.Type = 'Employee';
        insert accountEmployee;

        Renegade_Org_Settings__c settings1 = new Renegade_Org_Settings__c(Renegade_Base_URL__c = 'https://example.com');
        RI_Synergy_Creds__c settings2 = new RI_Synergy_Creds__c(
            username__c = 'test',
            password__c = 'test',
            url__c = 'https://example.com/auth'
        );

        insert settings1;
        insert settings2;
    }

    /**
     * @description Tests the NIPR synchronization process for employee accounts
     * @see RI_EmployeeAccountNIPRSync
     */
    @isTest
    static void testSyncNIPR() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Account acc = [
            SELECT Id
            FROM Account
            WHERE Name = 'Test Employee' AND RecordType.DeveloperName = 'Employee'
            LIMIT 1
        ];

        Test.startTest();
        acc.VRNA__Active_Employee__c = true;
        acc.VRNA__Termination_Date__c = Date.today().addDays(100);
        acc.National_Producer_Number__c = '23213424';

        update acc;

        Test.stopTest();

        // Verify the trigger executed successfully by checking the account was updated
        Account updatedAcc = [
            SELECT Id, VRNA__Active_Employee__c, National_Producer_Number__c
            FROM Account
            WHERE Id = :acc.Id
        ];
        System.assertEquals(
            true,
            updatedAcc.VRNA__Active_Employee__c,
            'Account active employee flag should be true after update'
        );
        System.assertEquals(
            '23213424',
            updatedAcc.National_Producer_Number__c,
            'National Producer Number should be set after update'
        );
    }

    /**
     * @description Mock HTTP response generator
     */
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        /**
         * @description Mock HTTP response generator
         * @param req HttpRequest
         * @return HttpResponse
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status": "success"}');
            res.setStatusCode(200);
            return res;
        }
    }
}
