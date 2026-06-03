/**
 * @description Payload builder for the `appointment.status_changed` event (§7.4).
 *
 * Produces the body posted to the partner when an Appointment__c's
 * `Carrier_Appointment_Status__c` changes. Referenced by the
 * `Appointment_Status` row of `RI_CallbackTriggerConfig__mdt` and instantiated
 * dynamically by `RI_CallbackDeliveryJob`.
 */
public with sharing class RI_ApptCallbackPayloadBuilder implements RI_CallbackPayloadBuilder {
    private static final String EVENT = 'appointment.status_changed';

    /**
     * @description Build the appointment.status_changed payload from the old/new appointment
     *              snapshots and the subscription.
     * @param oldRecord     Pre-update Appointment__c (for previousStatus); may be null.
     * @param newRecord     Post-update Appointment__c (current status, states).
     * @param subscription  The Callback__c being delivered (callbackId, externalReferenceId).
     * @return              The §7.4 payload map.
     */
    public Map<String, Object> build(SObject oldRecord, SObject newRecord, Callback__c subscription) {
        Appointment__c oldAppt = (Appointment__c) oldRecord;
        Appointment__c newAppt = (Appointment__c) newRecord;
        Logger.debug(
            'Building ' + EVENT + ' payload for appointment ' + newAppt.Id + ' (callback ' + subscription.Id + ')'
        );

        Map<String, Object> target = new Map<String, Object>{
            'object' => 'Appointment__c',
            'id' => newAppt.Id,
            'name' => newAppt.Name
        };

        Map<String, Object> data = new Map<String, Object>{
            'carrierAppointmentStatus' => newAppt.Carrier_Appointment_Status__c,
            'previousStatus' => oldAppt == null ? null : oldAppt.Carrier_Appointment_Status__c,
            'states' => splitStates(newAppt.State__c),
            'changedAt' => Datetime.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')
        };

        return new Map<String, Object>{
            'event' => EVENT,
            'callbackId' => subscription.Id,
            'target' => target,
            'data' => data,
            'externalReferenceId' => subscription.External_Reference_Id__c
        };
    }

    /**
     * @description Split a semicolon-delimited multipicklist state string into a list, dropping blanks.
     * @param raw  Raw State__c value (e.g. 'GA;FL'); null/blank yields an empty list.
     * @return     List of trimmed state codes.
     */
    private List<String> splitStates(String raw) {
        List<String> result = new List<String>();
        if (String.isBlank(raw)) {
            return result;
        }
        for (String part : raw.split(';')) {
            if (String.isNotBlank(part)) {
                result.add(part.trim());
            }
        }
        return result;
    }
}
