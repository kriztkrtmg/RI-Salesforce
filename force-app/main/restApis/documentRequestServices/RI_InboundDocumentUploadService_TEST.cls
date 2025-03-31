/**
 * @description       :
 * @author            : Binod
 * @group             :
 * @last modified on  : 07-26-2024
 **/
@isTest
public class RI_InboundDocumentUploadService_TEST {
	private static User adminUser;

	@testSetup
	static void setupTestData() {
		// Create test data such as Accounts and Policies.
		Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

		adminUser = RI_TestUtility.createUser('test', 'admin', profileId);

		//System.runAs(adminUser){

		Account testAccount = RI_TestUtility.createAccount('Test Account');
		testAccount.Id = null;
		//testAccount.OwnerId = adminUser.Id;
		insert testAccount;

		VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
		testPolicy.VRNA__Department__c = 'Personal';
		//testPolicy.OwnerId = adminUser.Id;
		insert testPolicy;
		// }
	}

	@isTest
	static void testCreateUploadRequestForAccount() {
		Account testAccount = [SELECT Id, Name, OwnerId FROM Account LIMIT 1];
		RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
		requestBody.parentId = testAccount.Id;
		requestBody.documentTypeCode = 'OTH';
		requestBody.attachmentType = 'PDF';
		requestBody.attachmentLabel = 'Test Document';
		requestBody.attachmentBlob = 'testBlob';
		requestBody.documentRequestId = 'testRequestId';

		Test.startTest();
		RI_VDocUploadFileRequest uploadRequest = RI_InboundDocumentUploadService.createUploadRequest(
			Account.SObjectType,
			testAccount.Id,
			requestBody,
			'test notes'
		);
		Test.stopTest();

		System.assertNotEquals(null, uploadRequest);
		System.assertEquals('Test Account', uploadRequest.accountName);
	}

	@isTest
	static void testCreateUploadRequestForPolicy() {
		VRNA__Policy__c testPolicy = [SELECT Id, Name, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
		Account testAccount = [SELECT Id, Name, OwnerId FROM Account WHERE Id = :testPolicy.VRNA__Account__c LIMIT 1];

		RI_IncomingDocumentUploadRequest requestBody = new RI_IncomingDocumentUploadRequest();
		requestBody.parentId = testPolicy.Id;
		requestBody.documentTypeCode = 'DOC';
		requestBody.attachmentType = 'PDF';
		requestBody.attachmentLabel = 'Test Document';
		requestBody.attachmentBlob = 'testBlob';
		requestBody.documentRequestId = 'testRequestId';

		Test.startTest();
		RI_VDocUploadFileRequest uploadRequest = RI_InboundDocumentUploadService.createUploadRequest(
			VRNA__Policy__c.SObjectType,
			testPolicy.Id,
			requestBody,
			'test notes'
		);
		Test.stopTest();

		System.assertNotEquals(null, uploadRequest);
		System.assertEquals('Test Account', uploadRequest.accountName);
		System.assertEquals(uploadRequest.policyId, testPolicy.Id, 'Upload file must return with policy.');
	}
	@isTest
	static void testProcessUploadRequest() {
		RI_VDocUploadFileRequest uploadRequest = new RI_VDocUploadFileRequest(
			'001XXXXXXXXXXXX',   // accountId
			'Test Account',      // accountName
			'005XXXXXXXXXXXX',   // userId
			'DummyUserName',     // addWho
			'PDF',               // fileType
			'Other File Type Desc', // fileTypeDesc
			'File Desc - LOB-Type-Exp', // fileDesc
			'DOC',               // fileCode
			'Test Document',     // fileName
			'testBlob',          // file
			null,                // policyId
			null,                // policyName
			null,                // claimId
			null,                // contactId
			null,                // agencyId
			null,                // taskId
			null,                // docOutreachId
			null,                // proposedCarrierId
			'Document Name: Test Document for account: Test Account', // notes
			null,                // cabinetId
			null                 // keywords
		);

		RI_SuccessResponse response;

		Test.startTest();
		response = RI_InboundDocumentUploadService.processUploadRequest(uploadRequest, '001XXXXXXXXXXXX');
		Test.stopTest();

		System.assertEquals(200, response.getCode(), 'Status code is not 200');
	}

	@isTest
	static void testHandleFileDeletion() {
		String docId = '068XXXXXXXXXXXX';

		RestRequest req = new RestRequest();
		RestResponse res = new RestResponse();
		RestContext.request = req;
		RestContext.response = res;

		Test.startTest();
		RI_InboundDocumentUploadService.handleFileDeletion(docId);
		Test.stopTest();

		System.assertEquals(200, RestContext.response.statusCode, 'Status code is not 200');
	}

	@isTest
	static void testIsValidRequest() {
		RI_IncomingDocumentUploadRequest validRequest = new RI_IncomingDocumentUploadRequest();
		validRequest.attachmentLabel = 'Test Document';
		validRequest.attachmentType = 'PDF';
		validRequest.attachmentBlob = 'testBlob';
		validRequest.documentTypeCode = 'DOC';

		Test.startTest();
		Boolean isValid = RI_InboundDocumentUploadService.isValidRequest(validRequest);

		System.assertEquals(true, isValid);

		RI_IncomingDocumentUploadRequest invalidRequest = new RI_IncomingDocumentUploadRequest();
		invalidRequest.attachmentLabel = '';
		invalidRequest.attachmentType = 'PDF';
		invalidRequest.attachmentBlob = 'testBlob';
		invalidRequest.documentTypeCode = 'DOC';

		isValid = RI_InboundDocumentUploadService.isValidRequest(invalidRequest);
		Test.stopTest();

		System.assertEquals(false, isValid);
	}

	@IsTest
	static void testSetErrorResponse() {
		String errorMessage = 'An error occurred during file upload';

		RestRequest req = new RestRequest();
		RestResponse res = new RestResponse();
		RestContext.request = req;
		RestContext.response = res;

		Test.startTest();
		RI_InboundDocumentUploadService.setErrorResponse(errorMessage);
		Test.stopTest();

		System.assertEquals(400, RestContext.response.statusCode, 'Status code is not 400');
	}

	@IsTest
	static void testExtractDocId() {
		String expectedDocId = '0691q000000XYZ';
		RestRequest request = new RestRequest();
		request.requestURI = '/services/apexrest/v1/documents/' + expectedDocId;

		Test.startTest();
		String actualDocId = RI_InboundDocumentUploadService.extractDocId(request);
		Test.stopTest();

		System.assertEquals(expectedDocId, actualDocId, 'Extracted document ID should match the expected value');
	}
}
