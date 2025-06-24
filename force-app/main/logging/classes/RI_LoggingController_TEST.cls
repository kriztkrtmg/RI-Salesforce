@isTest
private class RI_LoggingController_TEST {
    @testSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();

        System.runAs(testUser) {
            insert RI_TestUtility.createLogs(testUser);
        }
    }

    @isTest
    static void testGetAllSObjects() {
        Test.startTest();
        List<String> sObjects = RI_LoggingController.getAllSObjects();
        Test.stopTest();

        System.assertNotEquals(0, sObjects.size(), 'SObjects should be returned');
    }

    @isTest
    static void testFetchLogsWithLimit() {
        Test.startTest();
        RI_LoggingController.LogResponse response = RI_LoggingController.fetchLogs(
            'Created', // action
            '/api/v1/test', // apiPath
            null,
            null,
            null, // createdById, lastModifiedById, ownerId
            null, // recordId
            null, // sObjectType
            null, // status
            null, // user
            null,
            null, // startDate, endDate
            0,
            1, // offsetValue, chunkSize
            false,
            false,
            true // fetchAll, fetchCount, fetchWithLimit
        );
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(1, response.logs.size(), 'One log should be fetched');
        System.assertEquals('Created', response.logs[0].Action__c, 'Action should match');
    }

    @isTest
    static void testFetchLogsWithCount() {
        Test.startTest();
        RI_LoggingController.LogResponse response = RI_LoggingController.fetchLogs(
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            0,
            1,
            false,
            true,
            false // fetchCount = true
        );
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assert(response.totalCount > 0, 'Total count should be greater than 0');
    }

    @isTest
    static void testFetchLogsWithAllLogs() {
        Test.startTest();
        RI_LoggingController.LogResponse response = RI_LoggingController.fetchLogs(
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            0,
            10,
            true,
            false,
            false // fetchAll = true
        );
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assert(response.allLogs.size() > 0, 'All logs should be returned');
    }

    @isTest
    static void testFetchLogsWithDateRange() {
        Test.startTest();
        Date startDate = Date.today().addDays(-3);
        Date endDate = Date.today().addDays(2);

        RI_LoggingController.LogResponse response = RI_LoggingController.fetchLogs(
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            null,
            startDate,
            endDate,
            0,
            10,
            true,
            false,
            false
        );
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assert(response.allLogs.size() > 0, 'Logs within the date range should be returned');
    }

    @isTest
    static void testFetchLogsWithFilters() {
        Test.startTest();
        RI_LoggingController.LogResponse response = RI_LoggingController.fetchLogs(
            'Created',
            '/api/v1/test',
            null,
            null,
            null,
            '001FakeRecordId1',
            'Account',
            'Success',
            null,
            null,
            null,
            0,
            10,
            true,
            false,
            false
        );
        Test.stopTest();

        System.assertNotEquals(null, response, 'Response should not be null');
        System.assertEquals(1, response.allLogs.size(), 'Only one matching log should be returned');
        System.assertEquals('Created', response.allLogs[0].Action__c, 'Action should match');
        System.assertEquals('/api/v1/test', response.allLogs[0].API_Path__c, 'API path should match');
        System.assertEquals('Account', response.allLogs[0].SObject_Type__c, 'SObject type should match');
        System.assertEquals('Success', response.allLogs[0].Status__c, 'Status should match');
    }
}
