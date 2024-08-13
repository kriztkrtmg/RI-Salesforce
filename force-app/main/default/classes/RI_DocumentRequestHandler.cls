public with sharing class RI_DocumentRequestHandler {
	// Method to save Document Request record
	@AuraEnabled
	public static Document_Request__c saveDocumentRequest(String documentTypes, String otherDocuments, Id recordId) {
		if (!String.isBlank(recordId) && (!String.isBlank(documentTypes) || !String.isBlank(otherDocuments))) {
			List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(recordId);
			if (policies != null) {
				Document_Request__c docRequest = new Document_Request__c();
				docRequest.Document_Types__c = documentTypes;
				docRequest.Other_Documents__c = otherDocuments;
				docRequest.Policy__c = policies[0].Id;
				docRequest.Type__c = policies[0].VRNA__Department__c;
				docRequest.Product_Type__c = 'ANY';
				docRequest.Status__c = 'New';
				docRequest.Policy_Type__c = policies[0].VRNA__Policy_Type__c;

				insert docRequest;
				return docRequest;
			}
		}

		return null;
	}
}
