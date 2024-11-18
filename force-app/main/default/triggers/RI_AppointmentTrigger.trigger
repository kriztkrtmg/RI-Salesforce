trigger RI_AppointmentTrigger on Appointment__c(before insert) {
	RI_Appointment.execute(Trigger.old, Trigger.new);
}
