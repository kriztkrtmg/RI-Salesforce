@isTest
public class RI_RNQTestUtility {
    // Static counter to ensure unique IDs across all fake ID generations
    private static Integer idCounter = 1;

    /**
     * @description Creates a carrier appointment record for testing
     * @param state The state for the appointment
     * @param carrierAccountId carrier account Id
     * @param agent Logged in user Id
     * @return Appointment__c The created appointment record
     */
    @TestVisible
    static Appointment__c createCarrierAppointment(String state, Id carrierAccountId, Id agent) {
        Agency__c agency = createAgency('Test Agency');
        agency.Id = null;
        if (!Schema.sObjectType.Agency__c.isCreateable()) {
            throw new SecurityException('Insufficient permissions to create Agency records');
        }
        insert agency;

        Carrier_Code__c carrierCode = createCarrierCode(carrierAccountId, agency.Id);
        if (!Schema.sObjectType.Carrier_Code__c.isCreateable()) {
            throw new SecurityException('Insufficient permissions to create Carrier Code records');
        }
        insert carrierCode;

        Appointment__c appointment = new Appointment__c();
        appointment.Carrier_Code__c = carrierCode.Id;
        appointment.State__c = state;
        appointment.Carrier__c = carrierAccountId;
        appointment.Carrier_Appointment_Status__c = 'Not Started';
        appointment.Agent__c = agent;
        return appointment;
    }

    /**
     * @description Creates a test agency record
     * @param agencyName The name of the agency
     * @return Agency__c The created agency record
     */
    @TestVisible
    static Agency__c createAgency(String agencyName) {
        Agency__c a = new Agency__c();
        a.Id = getFakeId();
        a.Name = agencyName;
        a.Agency_Status__c = 'Active';
        a.Agency_Type__c = 'Retail';
        return a;
    }

    /**
     * @description Generates a fake ID for testing without eager loading child relationships
     * @return Id The generated fake ID
     */
    @TestVisible
    static Id getFakeId() {
        String result = String.valueOf(idCounter++);
        // Get only the key prefix without loading the full describe result
        String keyPrefix = Agency__c.getSObjectType().getDescribe().getKeyPrefix();
        return keyPrefix + '0'.repeat(12 - result.length()) + result;
    }

    /**
     * @description Creates a carrier code record for testing
     * @param carrierAccountId The ID of the carrier account
     * @param agencyId The ID of the agency
     * @return Carrier_Code__c The created carrier code record
     */
    @TestVisible
    static Carrier_Code__c createCarrierCode(Id carrierAccountId, Id agencyId) {
        Carrier_Code__c carrierCode = new Carrier_Code__c();
        carrierCode.Carrier__c = carrierAccountId;
        carrierCode.Name = 'Test carrierCode';
        carrierCode.Code_Type__c = 'Independent Code';
        carrierCode.State__c = 'GA';
        carrierCode.Agency_code__c = agencyId;
        return carrierCode;
    }
}
