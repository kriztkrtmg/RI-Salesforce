public with sharing class RI_AppointmentSelector {
    @AuraEnabled(cacheable=true)
    public static List<Appointment__c> getAppointmentsByAgent(String agentId) {
        return [
            SELECT
                Id,
                Name,
                Carrier__r.Name,
                Carrier_Code__c,
                Carrier_Code__r.Name,
                Carrier_Code_Type__c,
                State__c,
                Carrier_Appointment_Status__c
            FROM Appointment__c
            WHERE Agent__c = :agentId
        ];
    }
}
