public with sharing class RI_Request {
	interface HandleTrigger {
		void handle(Request__c[] history, Request__c[] current);
	}

	// Map of trigger handlers based on context
	static Map<String, Type> handlerMap = new Map<String, Type>{
		'BEFORE_INSERT' => BeforeInsert.class,
		'BEFORE_UPDATE' => BeforeUpdate.class,
		'AFTER_INSERT' => AfterInsert.class,
		'AFTER_UPDATE' => AfterUpdate.class
	};

	// Main execution method for trigger handling
	public static void execute(Request__c[] history, Request__c[] current) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		}
	}

	// AFTER INSERT handler
	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Request__c[] history, Request__c[] current) {
			handleAppointmentInsert(current);
		}
	}

	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(Request__c[] history, Request__c[] current) {
			populateRequestValues(current);
		}

		@SuppressWarnings('PMD.ApexCRUDViolation')
    private void populateRequestValues(Request__c[] createdRequests) {
      List<Id> carrierIds = new List<Id>();
      for (Request__c request : createdRequests) {
        carrierIds.add(request.Carrier_Name__c);
      }
			List<Account> accounts = [SELECT Id, Appointment_Requirements__c from Account WHERE Id IN :carrierIds];

			Map<Id, Account> accountsMap = new Map<Id, Account>(accounts);
			for (Request__c request : createdRequests) {
				if (
					request.Request_Type__c == 'Carrier Appointment' &&
					request.Request_Subtype__c == 'Appointment'
				) {
					request.Appointment_Requirement__c = accountsMap.get(request.Carrier_Name__c).Appointment_Requirements__c;
				}
			}
		}
	}

	// BEFORE UPDATE handler
	public with sharing class BeforeUpdate implements HandleTrigger {
		public void handle(Request__c[] history, Request__c[] current) {
			Map<Id, Request__c> historyMap = new Map<Id, Request__c>(history);
			for (Request__c request : current) {
				if (
					request.Carrier_Appointment_Status__c != 'Not Started' &&
					request.Carrier_Appointment_Status__c != historyMap.get(request.Id).Carrier_Appointment_Status__c
				) {
					request.Show_Toast_On_Appointment_Update__c = true;
				}
			}
		}
	}

	// AFTER UPDATE handler
	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(Request__c[] history, Request__c[] current) {
			handleAppointmentUpdate(current);
		}
	}

	// Method to handle Appointment creation on INSERT
	private static void handleAppointmentInsert(Request__c[] requests) {
		List<Appointment__c> appointments = new List<Appointment__c>();
		for (Request__c request : requests) {
			if (
				request.Request_Type__c == 'Carrier Appointment' &&
				request.Request_Subtype__c == 'Appointment' &&
				request.State_Applied_For__c != null &&
				request.Carrier_Name__c != null
			) {
				Appointment__c appointment = new Appointment__c(
					OwnerId = request.OwnerId,
					Carrier_Code__c = request.Carrier_Code__c,
					State__c = request.State_Applied_For__c,
					Carrier__c = request.Carrier_Name__c,
					Carrier_Appointment_Status__c = request.Carrier_Appointment_Status__c,
					Carrier_Appointment_Status_Date__c = request.Carrier_Appointment_Status_Date__c,
					Agent__c = request.Agent__c,
					Request__c = request.Id,
					Due_Date__c = request.Due_Date__c
				);
				appointments.add(appointment);
			}
		}
		if (!appointments.isEmpty()) {
			insert appointments;
		}
	}

	// Method to handle Appointment updates on UPDATE
	private static void handleAppointmentUpdate(Request__c[] requests) {
		Set<Id> requestIds = new Set<Id>();
		for (Request__c request : requests) {
			requestIds.add(request.Id);
		}

		Map<Id, Appointment__c> appointmentsMap = new Map<Id, Appointment__c>();

		// Fetch existing appointments linked to requests
		List<Appointment__c> appointments = [
			SELECT
				Id,
				OwnerId,
				Request__c,
				Carrier_Code__c,
				State__c,
				Carrier__c,
				Carrier_Appointment_Status__c,
				Carrier_Appointment_Status_Date__c,
				Due_Date__c,
				Agent__c
			FROM Appointment__c
			WHERE Request__c IN :requestIds
		];
		for (Appointment__c appointment : appointments) {
			appointmentsMap.put(appointment.Request__c, appointment);
		}

		List<Appointment__c> updatedAppointments = new List<Appointment__c>();
		for (Request__c request : requests) {
			if (
				request.Request_Type__c == 'Carrier Appointment' &&
				request.Request_Subtype__c == 'Appointment' &&
				appointmentsMap.containsKey(request.Id)
			) {
				// Retrieve the existing appointment to update
				Appointment__c existingAppointment = appointmentsMap.get(request.Id);

				// Update the existing appointment fields
				existingAppointment.OwnerId = request.OwnerId;
				existingAppointment.Carrier_Code__c = request.Carrier_Code__c;
				existingAppointment.State__c = request.State_Applied_For__c;
				existingAppointment.Carrier__c = request.Carrier_Name__c;
				existingAppointment.Carrier_Appointment_Status__c = request.Carrier_Appointment_Status__c;
				existingAppointment.Carrier_Appointment_Status_Date__c = request.Carrier_Appointment_Status_Date__c;
				existingAppointment.Agent__c = request.Agent__c;
				existingAppointment.Due_Date__c = request.Due_Date__c;

				updatedAppointments.add(existingAppointment);
			}
		}

		if (!updatedAppointments.isEmpty()) {
			update updatedAppointments;
		}
	}
}
