public with sharing class RI_Appointment {
	interface HandleTrigger {
		void handle(Appointment__c[] history, Appointment__c[] current);
	}

	// Map of trigger handlers based on context
	static Map<String, Type> handlerMap = new Map<String, Type>{ 'BEFORE_UPDATE' => BeforeUpdate.class };

	// Main execution method for trigger handling
	public static void execute(Appointment__c[] history, Appointment__c[] current) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		}
	}

	// BEFORE UPDATE Handler
	public with sharing class BeforeUpdate implements HandleTrigger {
		public void handle(Appointment__c[] history, Appointment__c[] current) {
			Map<Id, Appointment__c> historyMap = new Map<Id, Appointment__c>(history);
			for (Appointment__c appointment : current) {
				if (
					appointment.Carrier_Appointment_Status__c != 'Not Started' &&
					appointment.Carrier_Appointment_Status__c !=
					historyMap.get(appointment.Id).Carrier_Appointment_Status__c
				) {
					appointment.Show_Toast__c = true;
				}
			}
		}
	}
}
