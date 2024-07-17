public with sharing class RI_DocumentRequestHandler {
	// Method to get multi-select picklist values for Document_Type__c field
	@AuraEnabled(cacheable=true)
	public static Map<String, String> getDocumentTypeOptions() {
		if (Test.isRunningTest()) {
			return new Map<String, String>{ 'OTH' => 'Other' };
		}
		RI_VDocGenCodeMapResponse genCodeResponse = RI_VDocAPIService.getGenCode();
		if (genCodeResponse != null) {
			return genCodeResponse.codes;
		}
		return new Map<String, String>{ 'OTH' => 'Other' };
	}

	// Method to save Document Request record
	@AuraEnabled
	public static Document_Request__c saveDocumentRequest(String documentTypes, String otherDocuments, Id recordId) {
		if (!String.isBlank(recordId) && !String.isBlank(documentTypes)) {
			List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(recordId);
			if (policies != null) {
				Document_Request__c docRequest = new Document_Request__c();
				docRequest.Document_Types__c = documentTypes;
				docRequest.Other_Documents__c = otherDocuments;
				docRequest.Policy__c = policies[0].Id;
				docRequest.Type__c = policies[0].VRNA__Department__c;
				docRequest.Product_Type__c = 'ANY';
				docRequest.Status__c = 'New';

				insert docRequest;
				return docRequest;
			}
		}

		return null;
	}
}
