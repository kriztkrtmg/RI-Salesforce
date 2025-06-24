/**
 * @class RI_NIPR_Carrier_Appointment
 * @description Handler class for NIPR Carrier Appointment trigger events. This class implements a trigger pattern
 *              to handle different trigger contexts (before insert, after insert, etc.) for NIPR Carrier Appointment records.
 *              It manages the creation and updates of carrier appointments in the NIPR system.
 *
 * @author Binod Mishra
 * @created 2024
 */
public with sharing class RI_NIPR_Carrier_Appointment {
    /**
     * @description Interface for handling trigger events
     */
    public interface HandleTrigger {
        /**
         * @description Handles the trigger event for NIPR Carrier Appointment records
         * @param oldList List of old NIPR Carrier Appointment records
         * @param newList List of new NIPR Carrier Appointment records
         */
        void handle(NIPR_Carrier_Appointment__c[] oldList, NIPR_Carrier_Appointment__c[] newList);
    }

    /**
     * @description Map of trigger context to handler class type
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{ 'BEFORE_INSERT' => BeforeInsert.class };

    /**
     * @description Executes the appropriate trigger handler based on the trigger context
     * @param oldList List of old NIPR Carrier Appointment records
     * @param newList List of new NIPR Carrier Appointment records
     */
    public static void execute(NIPR_Carrier_Appointment__c[] oldList, NIPR_Carrier_Appointment__c[] newList) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(oldList, newList);
        }
    }

    /**
     * @description Handler class for before insert trigger events
     */
    public with sharing class BeforeInsert implements HandleTrigger {
        /**
         * @description Handles the before insert trigger event
         * @param oldList List of old NIPR Carrier Appointment records (empty for insert)
         * @param newList List of new NIPR Carrier Appointment records to be inserted
         */
        public void handle(NIPR_Carrier_Appointment__c[] oldList, NIPR_Carrier_Appointment__c[] newList) {
            handleAppointmentBeforeInsert(newList);
        }
    }

    /**
     * @description Handles the before insert trigger event for NIPR Carrier Appointments.
     *              This method associates carrier appointments with their corresponding NIPR licenses
     *              based on the employee account and state code.
     *
     * @param carrierAppointments List of NIPR Carrier Appointment records to be inserted
     */
    private static void handleAppointmentBeforeInsert(NIPR_Carrier_Appointment__c[] carrierAppointments) {
        Set<Id> accountIds = new Set<Id>();
        Set<String> states = new Set<String>();

        for (NIPR_Carrier_Appointment__c appointment : carrierAppointments) {
            if (appointment.Employee_Account__c != null && appointment.State_Code__c != null) {
                accountIds.add(appointment.Employee_Account__c);
                states.add(appointment.State_Code__c);
            }
        }

        Map<String, NIPR_License__c> licenseMap = new Map<String, NIPR_License__c>();
        if (!accountIds.isEmpty() && Schema.sObjectType.NIPR_License__c.isAccessible()) {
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
