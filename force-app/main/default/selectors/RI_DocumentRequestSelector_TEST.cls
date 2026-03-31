/**
 * @description Test class for RI_DocumentRequestSelector.
 *              Covers getDocumentRequestByIds with positive, negative, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_DocumentRequestSelector_TEST {
    @TestSetup
    static void setup() {
        List<Document_Request__c> requests = new List<Document_Request__c>();
        for (Integer i = 0; i < 3; i++) {
            Document_Request__c dr = RI_TestUtility.createDocumentRequest(false);
            requests.add(dr);
        }
        insert requests;
    }

    @isTest
    static void testGetDocumentRequestByIdsPositive() {
        List<Document_Request__c> requests = [SELECT Id FROM Document_Request__c];
        Set<Id> requestIds = new Map<Id, Document_Request__c>(requests).keySet();

        Test.startTest();
        List<Document_Request__c> result = RI_DocumentRequestSelector.getDocumentRequestByIds(requestIds);
        Test.stopTest();

        System.assertEquals(3, result.size(), 'Expected 3 document requests by Ids');
    }

    @isTest
    static void testGetDocumentRequestByIdsNotFound() {
        RI_DocumentRequestSelector.mockedData = new List<Document_Request__c>();

        Test.startTest();
        List<Document_Request__c> result = RI_DocumentRequestSelector.getDocumentRequestByIds(
            new Set<Id>{ RI_TestUtility.getFakeId(Document_Request__c.SObjectType) }
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 document requests for fake Ids');
    }

    @isTest
    static void testGetDocumentRequestByIdsWithMockedData() {
        Document_Request__c mockRequest = new Document_Request__c(Status__c = 'Draft', Type__c = 'New Business');
        RI_DocumentRequestSelector.mockedData = new List<Document_Request__c>{ mockRequest };

        Test.startTest();
        List<Document_Request__c> result = RI_DocumentRequestSelector.getDocumentRequestByIds(
            new Set<Id>{ RI_TestUtility.getFakeId(Document_Request__c.SObjectType) }
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked document request');
        System.assertEquals('Draft', result[0].Status__c, 'Status mismatch');
    }

    @isTest
    static void testSetFieldList() {
        List<String> customFields = new List<String>{ 'Id', 'Status__c' };

        Test.startTest();
        RI_DocumentRequestSelector.setFieldList(customFields);
        Test.stopTest();

        System.assert(true, 'setFieldList should not throw');
    }

    @isTest
    static void testGetDocumentRequestByIdsBulk() {
        List<Document_Request__c> mockRequests = new List<Document_Request__c>();
        Set<Id> fakeIds = new Set<Id>();
        for (Integer i = 0; i < 200; i++) {
            mockRequests.add(new Document_Request__c(Status__c = 'Draft'));
            fakeIds.add(RI_TestUtility.getFakeId(Document_Request__c.SObjectType));
        }
        RI_DocumentRequestSelector.mockedData = mockRequests;

        Test.startTest();
        List<Document_Request__c> result = RI_DocumentRequestSelector.getDocumentRequestByIds(fakeIds);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 mocked document requests');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}
