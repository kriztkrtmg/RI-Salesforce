@IsTest
public with sharing class RI_DocumentRequestQueueable_TEST {

    @IsTest
    private static void testDocumentRequestCalloutForSuccess() {
    	String documentResponse = '{"status": 200,"data":{"link":"https://renegadeinsurance.com"}}';

        Document_Request__c documentRequest = RI_Document_Request_TEST.createDocumentRequest();
        insert documentRequest;
        
        RI_DocumentRequestPayload documentRequestPayload = new RI_DocumentRequestPayload();
        documentRequestPayload.documentRequestId = documentRequest.Id;
        Map<Id, RI_DocumentRequestPayload> formRequests = new Map<Id, RI_DocumentRequestPayload>();
        
        formRequests.put(documentRequest.Id, documentRequestPayload);

        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(documentResponse);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(httpResponse);

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        Id jobId = System.enqueueJob(new RI_DocumentRequestQueueable(formRequests));
        Test.stopTest();

        System.assertEquals('Sent' , [SELECT Id , Status__c FROM Document_Request__c WHERE Id=:documentRequest.Id][0].Status__c);
    }
    
    @IsTest
    private static void testDocumentRequestCalloutForFailure() {
    	String documentResponse = '{"data":{"link":"https://renegadeinsurance.com"}}';

        Document_Request__c documentRequest = RI_Document_Request_TEST.createDocumentRequest();
        insert documentRequest;
        
        RI_DocumentRequestPayload documentRequestPayload = new RI_DocumentRequestPayload();
        documentRequestPayload.documentRequestId = documentRequest.Id;
        Map<Id, RI_DocumentRequestPayload> formRequests = new Map<Id, RI_DocumentRequestPayload>();
        
        formRequests.put(documentRequest.Id, documentRequestPayload);

        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(documentResponse);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(httpResponse);

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        Id jobId = System.enqueueJob(new RI_DocumentRequestQueueable(formRequests));
        Test.stopTest();

        System.assertEquals('Error' , [SELECT Id , Status__c FROM Document_Request__c WHERE Id=:documentRequest.Id][0].Status__c);
    }

    @IsTest
    private static void testDocumentRequestCalloutForError() {
    	String documentResponse = '{"data":{"link":"https://renegadeinsurance.com"}}';

        Document_Request__c documentRequest = RI_Document_Request_TEST.createDocumentRequest();
        insert documentRequest;
        
        RI_DocumentRequestPayload documentRequestPayload = new RI_DocumentRequestPayload();
        documentRequestPayload.documentRequestId = documentRequest.Id;
        Map<Id, RI_DocumentRequestPayload> formRequests = new Map<Id, RI_DocumentRequestPayload>();
        
        formRequests.put(documentRequest.Id, documentRequestPayload);

        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(400);
        httpResponse.setBody(documentResponse);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(httpResponse);

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        Id jobId = System.enqueueJob(new RI_DocumentRequestQueueable(formRequests));
        Test.stopTest();

        System.assertEquals('New' , [SELECT Id , Status__c FROM Document_Request__c WHERE Id=:documentRequest.Id][0].Status__c);
    }

}