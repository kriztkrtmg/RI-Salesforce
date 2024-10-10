@SuppressWarnings('PMD.MethodNamingConventions')
public with sharing class RI_NIPR_Line_of_Authority {
	public interface HandleTrigger {
		void handle(NIPR_Line_of_Authority__c[] oldList, NIPR_Line_of_Authority__c[] newList);
	}

	static Map<String, Type> handlerMap = new Map<String, Type>{ 'BEFORE_INSERT' => BeforeInsert.class };

	public static void execute(NIPR_Line_of_Authority__c[] oldList, NIPR_Line_of_Authority__c[] newList) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(oldList, newList);
		}
	}

	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(NIPR_Line_of_Authority__c[] oldList, NIPR_Line_of_Authority__c[] newList) {
			handleLoaBeforeInsert(newList);
		}
	}

	private static void handleLoaBeforeInsert(NIPR_Line_of_Authority__c[] lineOfAuthorities) {
		Set<Id> accountIds = new Set<Id>();
		Set<String> states = new Set<String>();

		Map<Id, String> loaAccountStateMap = new Map<Id, String>();

		for (NIPR_Line_of_Authority__c loa : lineOfAuthorities) {
			if (loa.Employee_Account__c != null && loa.State_Code__c != null) {
				accountIds.add(loa.Employee_Account__c);
				states.add(loa.State_Code__c);
				loaAccountStateMap.put(loa.Employee_Account__c, loa.State_Code__c);
			}
		}

		Map<String, NIPR_License__c> licenseMap = new Map<String, NIPR_License__c>();
		if (!accountIds.isEmpty()) {
			List<NIPR_License__c> licenses = [
				SELECT Id, Employee_Account__c, State_Code__c
				FROM NIPR_License__c
				WHERE Employee_Account__c IN :accountIds AND State_Code__c IN :states
			];

			for (NIPR_License__c license : licenses) {
				String key = license.Employee_Account__c + '-' + license.State_Code__c;
				licenseMap.put(key, license);
			}
		}

		for (NIPR_Line_of_Authority__c loa : lineOfAuthorities) {
			String key = loa.Employee_Account__c + '-' + loa.State_Code__c;
			if (licenseMap.containsKey(key)) {
				loa.License__c = licenseMap.get(key).Id;
			}
		}
	}
}
