public with sharing class RI_ClaimsTriggerHandler {
	interface HandleTrigger {
		void handle(VRNA__Claims__c[] history, VRNA__Claims__c[] current);
	}

	static Map<String, Type> handlerMap = new Map<String, Type>{
		'AFTER_INSERT' => AfterInsert.class,
		'AFTER_UPDATE' => AfterInsert.class
	};

	public static void execute(VRNA__Claims__c[] history, VRNA__Claims__c[] current) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(VRNA__Claims__c[] history, VRNA__Claims__c[] current) {
            RI_PolicyRiskFlagging.evaluateAndFlagClaimsRelatedRisk(current);
		}
	}

	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(VRNA__Claims__c[] history, VRNA__Claims__c[] current) {
            RI_PolicyRiskFlagging.evaluateAndFlagClaimsRelatedRisk(current);
		}
	}
}
