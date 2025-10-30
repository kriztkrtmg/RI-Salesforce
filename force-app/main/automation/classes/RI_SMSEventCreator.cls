/**
 * @description Helper class for creating Event records after SMS sending
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_SMSEventCreator {
    /**
     * @description Creates Event records for SMS messages sent
     * @param smsDetailWrappers List of SMS detail wrappers that were sent
     */
    public static void createSMSEventRecords(List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers) {
        try {
            if (smsDetailWrappers == null || smsDetailWrappers.isEmpty()) {
                return;
            }

            List<Event> eventsToCreate = buildEventRecords(smsDetailWrappers);

            if (!eventsToCreate.isEmpty()) {
                insertEventRecords(eventsToCreate);
            }
        } catch (Exception e) {
            Logger.error('Error creating SMS event records: ' + e.getMessage());
        }
    }

    /**
     * @description Builds Event records from SMS detail wrappers
     * @param smsDetailWrappers List of SMS detail wrappers
     * @return List<Event> List of Event records to create
     */
    private static List<Event> buildEventRecords(List<RI_CommAutomationSMSHelper.SMSDetailWrapper> smsDetailWrappers) {
        List<Event> eventsToCreate = new List<Event>();

        for (RI_CommAutomationSMSHelper.SMSDetailWrapper wrapper : smsDetailWrappers) {
            try {
                Event event = createEventForWrapper(wrapper);
                if (event != null) {
                    eventsToCreate.add(event);
                }
            } catch (Exception e) {
                Logger.error('Error creating SMS event: ' + e.getMessage());
            }
        }

        return eventsToCreate;
    }

    /**
     * @description Creates an Event record for an SMS detail wrapper
     * @param wrapper The SMS detail wrapper
     * @return Event The created Event record, or null if creation failed
     */
    private static Event createEventForWrapper(RI_CommAutomationSMSHelper.SMSDetailWrapper wrapper) {
        // Use the target record ID from the wrapper if available
        Id whatId = wrapper.targetRecordId;
        if (whatId == null) {
            Logger.warn('No target record ID available for SMS event creation');
            return null;
        }

        return createSMSEvent(whatId);
    }

    /**
     * @description Creates an Event record to track SMS communication history
     * @param whatId The ID of the target record (Account, Policy, etc.)
     * @return Event The created Event record, or null if creation failed
     */
    private static Event createSMSEvent(Id whatId) {
        if (!Schema.sObjectType.Event.isCreateable() || !Schema.sObjectType.Event.isAccessible()) {
            Logger.warn('User does not have access to create Event records');
            return null;
        }

        // Create new Event record
        Event event = new Event();
        event.WhatId = whatId;
        event.Subject = 'SMS Sent via Automation';
        event.StartDateTime = System.now();
        event.EndDateTime = System.now();
        event.Description = 'SMS sent via automation';
        event.Type = 'SMS';

        // Link to policy if the target record is a policy
        if (whatId.getSobjectType() == Schema.VRNA__Policy__c.SObjectType) {
            event.Policy__c = whatId;
        }

        return event;
    }

    /**
     * @description Inserts Event records with permission check
     * @param eventsToCreate List of Event records to insert
     */
    private static void insertEventRecords(List<Event> eventsToCreate) {
        if (Schema.sObjectType.Event.isCreateable()) {
            insert eventsToCreate;
            Logger.info('Created ' + eventsToCreate.size() + ' SMS event records');
        } else {
            Logger.warn('User does not have permission to create Event records');
        }
    }
}
