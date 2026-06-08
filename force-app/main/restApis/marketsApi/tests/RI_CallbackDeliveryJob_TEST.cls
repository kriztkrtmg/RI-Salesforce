/**
 * @description Tests for RI_CallbackDeliveryJob: success marks Delivered/resets failures; a
 *              transient failure increments Failure_Count__c and keeps Pending (re-enqueue is
 *              guarded off in tests); the final failure marks Failed and writes RI_Log__c.
 *              Defensively skips without the appointment/callback schema.
 */
@IsTest
private class RI_CallbackDeliveryJob_TEST {
    private class SuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"ok":true}');
            return res;
        }
    }

    private class FailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('boom');
            return res;
        }
    }

    private static Callback__c freshCallback() {
        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent', 'agent-x');
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME');
        Appointment__c appt = RI_MarketsApiTestDataFactory.insertAppointment(
            agent.Id,
            carrier.Id,
            'GA;FL',
            'Not Started'
        );
        return RI_MarketsApiTestDataFactory.insertCallback(appt.Id, 'https://api.agencyheight.com/hook');
    }

    private static SObject[] snapshots(Id apptId) {
        Appointment__c oldAppt = new Appointment__c(
            Id = apptId,
            Carrier_Appointment_Status__c = 'Not Started',
            State__c = 'GA;FL'
        );
        Appointment__c newAppt = new Appointment__c(
            Id = apptId,
            Carrier_Appointment_Status__c = 'Approved',
            State__c = 'GA;FL'
        );
        return new List<SObject>{ oldAppt, newAppt };
    }

    @IsTest
    static void execute_success_marksDelivered() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Callback__c cb = freshCallback();
        Id apptId = (Id) cb.Target_Record_Id__c;
        SObject[] snaps = snapshots(apptId);

        Test.setMock(HttpCalloutMock.class, new SuccessMock());
        Test.startTest();
        System.enqueueJob(new RI_CallbackDeliveryJob(cb.Id, 'RI_ApptCallbackPayloadBuilder', snaps[0], snaps[1]));
        Test.stopTest();

        Callback__c after = [
            SELECT Status__c, Failure_Count__c, Last_Delivered_At__c
            FROM Callback__c
            WHERE Id = :cb.Id
        ];
        System.assertEquals('Delivered', after.Status__c);
        System.assertEquals(0, after.Failure_Count__c);
        System.assertNotEquals(null, after.Last_Delivered_At__c);
    }

    @IsTest
    static void execute_transientFailure_incrementsAndStaysPending() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Callback__c cb = freshCallback();
        Id apptId = (Id) cb.Target_Record_Id__c;
        SObject[] snaps = snapshots(apptId);

        Test.setMock(HttpCalloutMock.class, new FailureMock());
        Test.startTest();
        System.enqueueJob(new RI_CallbackDeliveryJob(cb.Id, 'RI_ApptCallbackPayloadBuilder', snaps[0], snaps[1]));
        Test.stopTest();

        Callback__c after = [
            SELECT Status__c, Failure_Count__c, Last_Failure_Reason__c
            FROM Callback__c
            WHERE Id = :cb.Id
        ];
        System.assertEquals(1, after.Failure_Count__c, 'first failure increments to 1');
        System.assertEquals('Pending', after.Status__c, 'still pending, not yet exhausted');
        System.assertNotEquals(null, after.Last_Failure_Reason__c);
    }

    @IsTest
    static void execute_finalFailure_marksFailedAndLogs() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Callback__c cb = freshCallback();
        cb.Failure_Count__c = 2; // next failure hits MAX_ATTEMPTS (3)
        update cb;
        Id apptId = (Id) cb.Target_Record_Id__c;
        SObject[] snaps = snapshots(apptId);

        Test.setMock(HttpCalloutMock.class, new FailureMock());
        Test.startTest();
        System.enqueueJob(new RI_CallbackDeliveryJob(cb.Id, 'RI_ApptCallbackPayloadBuilder', snaps[0], snaps[1]));
        Test.stopTest();

        Callback__c after = [SELECT Status__c, Failure_Count__c FROM Callback__c WHERE Id = :cb.Id];
        System.assertEquals('Failed', after.Status__c, 'exhausted → Failed');
        System.assertEquals(3, after.Failure_Count__c);
        System.assertEquals(1, [SELECT COUNT() FROM RI_Log__c WHERE Record_ID__c = :cb.Id], 'final failure logged');
    }

    @IsTest
    static void execute_unknownBuilder_recordsFailure() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Callback__c cb = freshCallback();
        Id apptId = (Id) cb.Target_Record_Id__c;
        SObject[] snaps = snapshots(apptId);

        Test.startTest();
        System.enqueueJob(new RI_CallbackDeliveryJob(cb.Id, 'RI_NoSuchBuilderClass', snaps[0], snaps[1]));
        Test.stopTest();

        Callback__c after = [SELECT Failure_Count__c, Last_Failure_Reason__c FROM Callback__c WHERE Id = :cb.Id];
        System.assertEquals(1, after.Failure_Count__c, 'payload build error counts as a failed attempt');
    }
}
