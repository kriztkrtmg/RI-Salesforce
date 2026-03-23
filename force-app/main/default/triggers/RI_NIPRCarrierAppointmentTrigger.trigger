trigger RI_NIPRCarrierAppointmentTrigger on NIPR_Carrier_Appointment__c(before insert) {
    RI_NIPR_Carrier_Appointment.execute(Trigger.old, Trigger.new);
}
