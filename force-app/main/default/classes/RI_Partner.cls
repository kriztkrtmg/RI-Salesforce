@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity')
public with sharing class RI_Partner {
	interface HandleTrigger {
		void handle(Partner__c[] history, Partner__c[] current);
	}

	static Map<String, Type> handlerMap = new Map<String, Type>{
		'AFTER_INSERT' => AfterInsert.class,
		'AFTER_UPDATE' => AfterUpdate.class
	};

	public static void execute(Partner__c[] history, Partner__c[] current) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Partner__c[] history, Partner__c[] current) {
			RI_PartnerShare_Helper.sharePartnersWithAgencyMembers(current);
		}
	}

	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(Partner__c[] history, Partner__c[] current) {
			List<Partner__c> ownerUpdatedPartners = new List<Partner__c>();
			Map<Id, Partner__c> historyMap = new Map<Id, Partner__c>(history);
			for (Partner__c partner : current) {
				if (partner.OwnerId != historyMap.get(partner.Id).OwnerId) {
					ownerUpdatedPartners.add(partner);
				}
			}
			if (!ownerUpdatedPartners.isEmpty()) {
				RI_PartnerShare_Helper.sharePartnersWithAgencyMembers(ownerUpdatedPartners);
			}
		}
	}
}
