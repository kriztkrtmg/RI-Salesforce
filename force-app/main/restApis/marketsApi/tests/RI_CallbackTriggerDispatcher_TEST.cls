/**
 * @description Tests for RI_CallbackTriggerDispatcher: fires when a watched field changes, no-ops when it
 *              does not, and no-ops when no config exists for the SObject. Config is injected via
 *              the TestVisible override so the tests do not depend on org CMDT rows. A success
 *              HttpCalloutMock is installed so the enqueued delivery job completes at stopTest.
 *              Defensively skips without the appointment/callback schema.
 */
@IsTest
private class RI_CallbackTriggerDispatcher_TEST {
    private class SuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"ok":true}');
            return res;
        }
    }

    private static RI_CallbackTriggerConfig__mdt appointmentConfig() {
        return new RI_CallbackTriggerConfig__mdt(
            SObject__c = 'Appointment__c',
            Watched_Fields__c = 'Carrier_Appointment_Status__c',
            Event_Type__c = 'appointment.status_changed',
            Payload_Builder__c = 'RI_ApptCallbackPayloadBuilder'
        );
    }

    @IsTest
    static void run_watchedFieldChanged_deliversCallback() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;

        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent', 'agent-x');
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME');
        Appointment__c appt = RI_MarketsApiTestDataFactory.insertAppointment(
            agent.Id,
            carrier.Id,
            'GA;FL',
            'Not Started'
        );
        Callback__c cb = RI_MarketsApiTestDataFactory.insertCallback(appt.Id, 'https://api.agencyheight.com/hook');

        Appointment__c oldAppt = appt.clone(true, true, true, true);
        oldAppt.Carrier_Appointment_Status__c = 'Not Started';
        Appointment__c newAppt = appt.clone(true, true, true, true);
        newAppt.Carrier_Appointment_Status__c = 'Approved';

        RI_CallbackTriggerDispatcher.configOverride = new List<RI_CallbackTriggerConfig__mdt>{ appointmentConfig() };
        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
        RI_CallbackTriggerDispatcher.run(
            'Appointment__c',
            new Map<Id, SObject>{ oldAppt.Id => oldAppt },
            new Map<Id, SObject>{ newAppt.Id => newAppt }
        );
        Test.stopTest();

        Callback__c after = [SELECT Status__c, Last_Delivered_At__c FROM Callback__c WHERE Id = :cb.Id];
        System.assertEquals('Delivered', after.Status__c, 'delivery job ran and marked delivered');
        System.assertNotEquals(null, after.Last_Delivered_At__c);
    }

    @IsTest
    static void run_watchedFieldUnchanged_noDelivery() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;

        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent', 'agent-x');
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME');
        Appointment__c appt = RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, carrier.Id, 'GA', 'Not Started');
        Callback__c cb = RI_MarketsApiTestDataFactory.insertCallback(appt.Id, 'https://api.agencyheight.com/hook');

        // Same watched-field value old vs new.
        Appointment__c oldAppt = appt.clone(true, true, true, true);
        Appointment__c newAppt = appt.clone(true, true, true, true);

        RI_CallbackTriggerDispatcher.configOverride = new List<RI_CallbackTriggerConfig__mdt>{ appointmentConfig() };

        Test.startTest();
        RI_CallbackTriggerDispatcher.run(
            'Appointment__c',
            new Map<Id, SObject>{ oldAppt.Id => oldAppt },
            new Map<Id, SObject>{ newAppt.Id => newAppt }
        );
        Test.stopTest();

        Callback__c after = [SELECT Status__c FROM Callback__c WHERE Id = :cb.Id];
        System.assertEquals('Pending', after.Status__c, 'no watched-field change → no delivery');
    }

    @IsTest
    static void run_noConfigForObject_noOp() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;

        RI_CallbackTriggerDispatcher.configOverride = new List<RI_CallbackTriggerConfig__mdt>{};

        // Build a syntactically valid fake Id using Appointment__c's real key prefix; the dispatcher
        // no-ops on missing config before any DML, so the record need not exist.
        Appointment__c newAppt = new Appointment__c(Id = RI_TestUtility.getFakeId(Appointment__c.SObjectType));
        Test.startTest();
        RI_CallbackTriggerDispatcher.run('Appointment__c', null, new Map<Id, SObject>{ newAppt.Id => newAppt });
        Test.stopTest();
        System.assert(true, 'no config → silent no-op, no exception');
    }
}
