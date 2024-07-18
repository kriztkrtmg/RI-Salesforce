@IsTest
public class RI_DocumentRequestHandler_TEST {
	@IsTest
	private static void createDocumentRequest() {
		Account account = RI_TestUtility.createAccount('Personal Account');
		insert account;

		VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
		policy.VRNA__Department__c = 'Personal';
		insert policy;

		Test.startTest();
		Document_Request__c docRequestRecord = RI_DocumentRequestHandler.saveDocumentRequest(
			'OTH',
			'otherDocuments',
			policy.Id
		);
		Test.stopTest();

		System.assertEquals(docRequestRecord != null, true, 'Document request should be created.');
	}
}
