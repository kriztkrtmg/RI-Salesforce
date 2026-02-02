/**
 * @description Trigger handler for Request__c object that manages request processing, email sending, and callout operations.
 * Handles both regular requests and those created from underwriting submissions with different email routing logic.
 * @date 2026-01-21
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_Request {
    /**
     * @description Interface for handling trigger events
     */
    interface HandleTrigger {
        /**
         * @description Handles the trigger event for Request__c records
         * @param history List of old Request__c records
         * @param current List of new Request__c records
         */
        void handle(Request__c[] history, Request__c[] current);
    }

    /**
     * @description Map of trigger handlers based on context
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{
        'BEFORE_INSERT' => BeforeInsert.class,
        'BEFORE_UPDATE' => BeforeUpdate.class,
        'AFTER_INSERT' => AfterInsert.class,
        'AFTER_UPDATE' => AfterUpdate.class
    };

    /**
     * @description Main execution method for trigger handling
     * @param history List of old Request__c records
     * @param current List of new Request__c records
     */
    public static void execute(Request__c[] history, Request__c[] current) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        }
    }

    /**
     * @description Handler class for after insert trigger events
     * @param history List of old Request__c records
     * @param current List of new Request__c records
     */
    public with sharing class AfterInsert implements HandleTrigger {
        /**
         * @description Method to handle Appointment creation on INSERT
         * @param history List of old Request__c records
         * @param current List of new Request__c records
         */
        public void handle(Request__c[] history, Request__c[] current) {
            handleAppointmentInsert(current);
        }
    }

    /**
     * @description Handler class for before insert trigger events
     * @param history List of old Request__c records
     * @param current List of new Request__c records
     */
    public with sharing class BeforeInsert implements HandleTrigger {
        /**
         * @description Method to handle request values on INSERT
         * @param history List of old Request__c records
         * @param current List of new Request__c records
         */
        public void handle(Request__c[] history, Request__c[] current) {
            populateRequestValues(current);
        }

        /**
         * @description Method to populate request values
         * @param createdRequests List of Request__c records
         */
        private void populateRequestValues(Request__c[] createdRequests) {
            List<Id> carrierIds = new List<Id>();
            for (Request__c request : createdRequests) {
                carrierIds.add(request.Carrier_Name__c);
            }
            List<Account> accounts = [SELECT Id, Appointment_Requirements__c FROM Account WHERE Id IN :carrierIds];
            Map<Id, Account> accountsMap = new Map<Id, Account>(accounts);
            for (Request__c request : createdRequests) {
                if (request.Request_Type__c == 'Carrier Appointment' && request.Request_Subtype__c == 'Appointment') {
                    request.Appointment_Requirement__c = accountsMap.get(request.Carrier_Name__c)
                        .Appointment_Requirements__c;
                    request.Carrier_Appointment_Activity_Date__c = Date.today();
                }
            }
        }
    }

    /**
     * @description Handler class for before update trigger events
     * @param history List of old Request__c records
     * @param current List of new Request__c records
     */
    public with sharing class BeforeUpdate implements HandleTrigger {
        /**
         * @description Method to handle Appointment updates on UPDATE
         * @param history List of old Request__c records
         * @param current List of new Request__c records
         */
        public void handle(Request__c[] history, Request__c[] current) {
            Map<Id, Request__c> historyMap = new Map<Id, Request__c>(history);
            for (Request__c request : current) {
                // only process carrier appointment requests
                if (request.Request_Type__c != 'Carrier Appointment' || request.Request_Subtype__c != 'Appointment') {
                    continue;
                }

                Request__c oldRequest = historyMap.get(request.Id);

                // Check if status changed
                Boolean statusChanged =
                    request.Carrier_Appointment_Status__c != 'Not Started' &&
                    request.Carrier_Appointment_Status__c != oldRequest.Carrier_Appointment_Status__c;

                // Check if note activity count changed
                Boolean noteActivityChanged = request.Note_Activity_Count__c != oldRequest.Note_Activity_Count__c;

                if (statusChanged) {
                    request.Show_Toast_On_Appointment_Update__c = true;
                    request.Carrier_Appointment_Activity_Date__c = Date.today();
                } else if (noteActivityChanged) {
                    // Update activity date when notes are added/updated
                    request.Carrier_Appointment_Activity_Date__c = Date.today();
                }
            }
        }
    }

    /**
     * @description Handler class for after update trigger events
     * @param history List of old Request__c records
     * @param current List of new Request__c records
     */
    public with sharing class AfterUpdate implements HandleTrigger {
        /**
         * @description Method to handle Appointment updates on UPDATE
         * @param history List of old Request__c records
         * @param current List of new Request__c records
         */
        public void handle(Request__c[] history, Request__c[] current) {
            handleAppointmentUpdate(current);
        }
    }

    /**
     * @description Method to handle Appointment creation on INSERT
     * @param requests List of Request__c records
     */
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

    /**
     * @description Method to handle Appointment updates on UPDATE
     * @param requests List of Request__c records
     */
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
