trigger RI_AppointmentTrigger on Appointment__c(before update, after update) {
    if (Trigger.isBefore && Trigger.isUpdate) {
        RI_Appointment.execute(Trigger.old, Trigger.new);
    } else if (Trigger.isAfter && Trigger.isUpdate) {
        RI_CallbackTriggerDispatcher.run('Appointment__c', Trigger.oldMap, Trigger.newMap);
    }
}
