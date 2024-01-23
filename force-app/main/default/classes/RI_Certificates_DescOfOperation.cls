public class RI_Certificates_DescOfOperation implements Database.Batchable<sObject> {
	private Map<Id, String> descriptionOfOperationsMap;
	public RI_Certificates_DescOfOperation(Map<Id, String> descriptionOfOperationsMap) {
		this.descriptionOfOperationsMap = descriptionOfOperationsMap;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		Set<Id> certificateIds = descriptionOfOperationsMap.keySet();
		String query = 'SELECT Id, VRNA__Description_of_Operations_Property__c FROM VRNA__Certificates_Evidence__c WHERE Id IN :certificateIds';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<VRNA__Certificates_Evidence__c> certificates) {
		List<VRNA__Certificates_Evidence__c> certificatesToUpdate = new List<VRNA__Certificates_Evidence__c>();
		
		for (VRNA__Certificates_Evidence__c certificate : certificates) {
			certificate.VRNA__Description_of_Operations_Property__c = descriptionOfOperationsMap.get(certificate.Id);
			certificatesToUpdate.add(certificate);
		}
		if (!certificatesToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(certificatesToUpdate, false);
			Logger.info('RI_Certificates_DescOfOperation Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_Certificates_DescOfOperation Batch Completed');
		Logger.saveLog();
	}
}