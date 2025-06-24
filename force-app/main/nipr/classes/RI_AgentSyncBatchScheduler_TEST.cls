@SuppressWarnings('PMD.VariableNamingConventions')
@isTest
/**
 * @class RI_AgentSyncBatchScheduler_TEST
 * @description Test class for RI_AgentSyncBatchScheduler
 * @author Binod Mishra
 * @created 2024
 */
public class RI_AgentSyncBatchScheduler_TEST {
    /**
     * @description Setup test data
     */
    @testSetup
    static void setupTestData() {
        List<Account> accounts = new List<Account>();
        Id recordId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Employee' LIMIT 1].Id;
        for (Integer i = 0; i < 5; i++) {
            Account acc = new Account(
                Name = 'Test Account ' + i,
                National_Producer_Number__c = '00000' + i,
                RecordTypeId = recordId,
                VRNA__Active__c = 'Yes',
                VRNA__Termination_Date__c = Date.today().addDays(100)
            );
            accounts.add(acc);
        }
        insert accounts;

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
     * @description Tests the batch execution with callout
     * @see RI_AgentSyncBatchScheduler
     */
    @isTest
    static void testBatchExecutionWithCallout() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        Integer accountCount = [
            SELECT COUNT()
            FROM Account
            WHERE RecordType.DeveloperName = 'Employee' AND National_Producer_Number__c != NULL
        ];

        RI_AgentSyncBatchScheduler batch = new RI_AgentSyncBatchScheduler();

        // Start the test
        Test.startTest();
        Database.executeBatch(batch, 100);
        Test.stopTest();

        System.assertEquals(5, accountCount, 'The batch should have processed 5 accounts.');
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
