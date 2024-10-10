public with sharing class RI_NIPR_Carrier_Appointment {
	public interface HandleTrigger {
		void handle(NIPR_Carrier_Appointment__c[] oldList, NIPR_Carrier_Appointment__c[] newList);
	}

	static Map<String, Type> handlerMap = new Map<String, Type>{ 'BEFORE_INSERT' => BeforeInsert.class };

	public static void execute(NIPR_Carrier_Appointment__c[] oldList, NIPR_Carrier_Appointment__c[] newList) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(oldList, newList);
		}
	}

	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(NIPR_Carrier_Appointment__c[] oldList, NIPR_Carrier_Appointment__c[] newList) {
			handleAppointmentBeforeInsert(newList);
		}
	}

	private static void handleAppointmentBeforeInsert(NIPR_Carrier_Appointment__c[] carrierAppointments) {
		Set<Id> accountIds = new Set<Id>();
		Set<String> states = new Set<String>();

		Map<Id, String> appointmentAccountStateMap = new Map<Id, String>();

		for (NIPR_Carrier_Appointment__c appointment : carrierAppointments) {
			if (appointment.Employee_Account__c != null && appointment.State_Code__c != null) {
				accountIds.add(appointment.Employee_Account__c);
				states.add(appointment.State_Code__c);
				appointmentAccountStateMap.put(appointment.Employee_Account__c, appointment.State_Code__c);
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

		for (NIPR_Carrier_Appointment__c appointment : carrierAppointments) {
			String key = appointment.Employee_Account__c + '-' + appointment.State_Code__c;
			if (licenseMap.containsKey(key)) {
				appointment.License__c = licenseMap.get(key).Id;
			}
		}
	}
}
