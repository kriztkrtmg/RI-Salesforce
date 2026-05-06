@IsTest
public with sharing class RI_CommissionSyncController_TEST {
    private class AcceptedMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(202);
            response.setBody('');
            response.setHeader('x-amzn-RequestId', 'req-test-001');
            return response;
        }
    }

    private class ServerErrorMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(500);
            response.setBody('{"error":"boom"}');
            return response;
        }
    }

    private static void seedLambdaConfig() {
        AWS_Lambda_Config__mdt cfg = new AWS_Lambda_Config__mdt();
        cfg.Function_Name__c = 'CommissionDisbursement';
        cfg.Named_Credential__c = 'callout:AWS_Lambda';
        cfg.Invocation_Type__c = 'Event';
        cfg.Timeout_Ms__c = 30000;
        RI_AwsLambdaService.setConfigForTest(cfg);
    }

    private static void clearLock() {
        try {
            Cache.Org.remove(RI_CommissionSyncController.LOCK_KEY);
        } catch (Exception e) {
            // partition absent in test context; safe to ignore
        }
    }

    @IsTest
    static void triggerInvokesLambdaAndSetsLock() {
        seedLambdaConfig();
        clearLock();
        Test.setMock(HttpCalloutMock.class, new AcceptedMock());

        Test.startTest();
        RI_CommissionSyncController.TriggerResult result = RI_CommissionSyncController.triggerCommissionSync();
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertEquals(900, result.cooldownSeconds);
        System.assert(
            Cache.Org.contains(RI_CommissionSyncController.LOCK_KEY),
            'Lock should be set after successful invocation'
        );
    }

    @IsTest
    static void triggerWhenLockedThrows() {
        seedLambdaConfig();
        String lockJson = JSON.serialize(
            new Map<String, Object>{
                'userId' => UserInfo.getUserId(),
                'userName' => 'Someone Else',
                'triggeredAtMs' => System.now().getTime() - 60000
            }
        );
        try {
            Cache.Org.put(RI_CommissionSyncController.LOCK_KEY, lockJson, 900);
        } catch (Exception e) {
            // In an org without platform cache capacity, the lock can't be set, so this test
            // path isn't exercisable. Bail quietly rather than fail.
            return;
        }

        Boolean threw = false;
        Test.startTest();
        try {
            RI_CommissionSyncController.triggerCommissionSync();
        } catch (AuraHandledException e) {
            threw = true;
        }
        Test.stopTest();

        System.assert(threw, 'Second trigger while locked should throw');
    }

    @IsTest
    static void triggerFailureDoesNotSetLock() {
        seedLambdaConfig();
        clearLock();
        Test.setMock(HttpCalloutMock.class, new ServerErrorMock());

        Boolean threw = false;
        Test.startTest();
        try {
            RI_CommissionSyncController.triggerCommissionSync();
        } catch (AuraHandledException e) {
            threw = true;
        }
        Test.stopTest();

        System.assert(threw, 'Lambda 500 should throw');
        System.assertEquals(
            false,
            Cache.Org.contains(RI_CommissionSyncController.LOCK_KEY),
            'Lock must NOT be set on failure so user can retry'
        );
    }

    @IsTest
    static void getSyncStatusReportsUnlocked() {
        clearLock();
        Test.startTest();
        RI_CommissionSyncController.SyncStatus status = RI_CommissionSyncController.getSyncStatus();
        Test.stopTest();

        System.assertEquals(false, status.locked);
        System.assertEquals(0, status.remainingSeconds);
    }

    @IsTest
    static void getSyncStatusReportsLockedWithRemaining() {
        String lockJson = JSON.serialize(
            new Map<String, Object>{
                'userId' => UserInfo.getUserId(),
                'userName' => 'Test User',
                'triggeredAtMs' => System.now().getTime() - 60000
            }
        );
        try {
            Cache.Org.put(RI_CommissionSyncController.LOCK_KEY, lockJson, 900);
        } catch (Exception e) {
            return;
        }

        Test.startTest();
        RI_CommissionSyncController.SyncStatus status = RI_CommissionSyncController.getSyncStatus();
        Test.stopTest();

        System.assertEquals(true, status.locked);
        System.assert(status.remainingSeconds > 0 && status.remainingSeconds <= 900);
        System.assertEquals('Test User', status.lastTriggeredByUserName);
    }
}
