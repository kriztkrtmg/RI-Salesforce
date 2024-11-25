trigger RI_AppointmentTrigger on Appointment__c(before update) {
	RI_Appointment.execute(Trigger.old, Trigger.new);
}
