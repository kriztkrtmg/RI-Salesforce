public with sharing class RI_AgentAcquisitionFormController {
	private static void createAgentAcquisitionOutreachForm(Id accountId) {
		if (accountId != null) {
			List<Contact> contacts = [SELECT Id FROM Contact WHERE accountId = :accountId AND email != NULL];
			Outreach__C outreach = new Outreach__c();
			outreach.Account__c = accountId;
			if (contacts != null && !contacts.isEmpty()) {
				outreach.Contact__c = contacts[0].Id;
			}
			outreach.Product_Type__c = 'AGENT_ACQUISITION_FORM';
			outreach.Insurance_Type__c = 'DEFAULT';
			outreach.FlowType__c = 'AGENT_ACQUISITION';

			insert outreach;
		}
	}

	@AuraEnabled(cacheable=false)
	public static String getOrCreateAgentAcquisitionOutreachForm(Id accountId) {
		if (accountId != null) {
			List<Outreach__C> outreaches = [SELECT Id, Outreach_URL__c FROM Outreach__C WHERE Account__c = :accountId];
			if (outreaches != null && !outreaches.isEmpty()) {
				return outreaches[0].Outreach_URL__c;
			} else {
				createAgentAcquisitionOutreachForm(accountId);
			}
		}
		return null;
	}

	@AuraEnabled
	public static String regenerateAgentAcquisitionOutreachForm(Id accountId) {
		if (accountId != null) {
			// Delete existing Outreach records
			List<Outreach__c> outreaches = [SELECT Id FROM Outreach__c WHERE Account__c = :accountId];
			if (!outreaches.isEmpty()) {
				delete outreaches;
				return 'Link removed successfully.';
			}
		}
		return null;
	}
}
