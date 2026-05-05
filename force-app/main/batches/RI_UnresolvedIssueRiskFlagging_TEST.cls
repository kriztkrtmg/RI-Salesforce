@isTest
private class RI_UnresolvedIssueRiskFlagging_TEST {
    @testSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();
        testUser.VRNA__Account_Manager__c = true;
        update testUser;

        System.runAs(testUser) {
            // Create test Accounts
            Account testAccount1 = RI_TestUtility.createAccount('Test Account 1');
            testAccount1.VRNA__Email__c = 'testAccount1@yopmail.com';
            testAccount1.Phone = '3333333333';

            Account testAccount2 = RI_TestUtility.createAccount('Test Account 2');
            testAccount2.VRNA__Email__c = 'testAccount2@yopmail.com';
            testAccount2.Phone = '2222222222';

            insert new List<Account>{ testAccount1, testAccount2 };

            // Create Test Policies
            VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount1.Id, null, false);
            VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount2.Id, null, false);

            insert new List<VRNA__Policy__c>{ policy1, policy2 };
        }
    }

    @isTest
    static void testBatchJob() {
        // Create test Call Logs
        List<Call_Log__c> callLogs = new List<Call_Log__c>();

        // Calls for testAccount1 (should NOT get flagged, resolution rate > 25%)
        for (Integer i = 0; i < 5; i++) {
            Call_Log__c callLog = RI_TestUtility.createCallLog('CALL-' + i);
            callLog.Customer_Number__c = '3333333333';
            callLog.Direction__c = 'In Bound';
            callLog.Resolution__c = (i < 3) ? 'Resolved' : 'Unresolved';
            callLogs.add(callLog);
        }

        // Calls for testAccount2 (should get flagged, resolution rate <= 25%)
        for (Integer i = 0; i < 5; i++) {
            Call_Log__c callLog = RI_TestUtility.createCallLog('CALL-UNRESOLVED-' + i);
            callLog.Customer_Number__c = '2222222222';
            callLog.Direction__c = 'In Bound';
            callLog.Resolution__c = (i > 3) ? 'Resolved' : 'Unresolved';
            callLogs.add(callLog);
        }

        insert callLogs;

        Test.startTest();
        Database.executeBatch(new RI_UnresolvedIssueRiskFlagging());
        Test.stopTest();

        // Validate testAccount1 policy remains unchanged
        Account testAccount1 = [SELECT Id FROM Account WHERE Phone = '3333333333' LIMIT 1];
        VRNA__Policy__c policy1 = [
            SELECT Engagement_Related_Risk__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :testAccount1.Id
            LIMIT 1
        ];
        System.assert(policy1.Engagement_Related_Risk__c == null, 'Unresolved Issue should NOT be flagged');

        // Validate testAccount2 policy includes 'Unresolved Issue'
        Account testAccount2 = [SELECT Id FROM Account WHERE Phone = '2222222222' LIMIT 1];
        VRNA__Policy__c policy2 = [
            SELECT Engagement_Related_Risk__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :testAccount2.Id
            LIMIT 1
        ];
        // Batch is disabled (Unresolved_Issue picklist value retired).
        // Verify no flag was added. Re-enable when Service_Related_Risks__c exists.
        System.assert(
            policy2.Engagement_Related_Risk__c == null ||
            !policy2.Engagement_Related_Risk__c.split(';').contains('Unresolved_Issue'),
            'Policy2 should NOT include Unresolved_Issue (batch is a no-op)'
        );
    }
}
