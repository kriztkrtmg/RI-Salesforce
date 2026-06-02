/**
 * @description Tests for RI_ApptCallbackPayloadBuilder (§7.4 payload shape) and
 *              RI_CallbackSignature (HMAC hex). Pure in-memory — Appointment__c/Callback__c are
 *              constructed without DML, so these run regardless of org schema.
 */
@IsTest
private class RI_ApptCallbackPayloadBuilder_TEST {
    @IsTest
    static void build_producesExpectedShape() {
        Appointment__c oldAppt = new Appointment__c(Carrier_Appointment_Status__c = 'In Progress', State__c = 'GA;FL');
        Appointment__c newAppt = new Appointment__c(Carrier_Appointment_Status__c = 'Approved', State__c = 'GA;FL');
        Callback__c subscription = new Callback__c(External_Reference_Id__c = 'ah-req-001');

        Test.startTest();
        Map<String, Object> payload = new RI_ApptCallbackPayloadBuilder().build(oldAppt, newAppt, subscription);
        Test.stopTest();

        System.assertEquals('appointment.status_changed', payload.get('event'));
        System.assertEquals('ah-req-001', payload.get('externalReferenceId'));

        Map<String, Object> target = (Map<String, Object>) payload.get('target');
        System.assertEquals('Appointment__c', target.get('object'));

        Map<String, Object> data = (Map<String, Object>) payload.get('data');
        System.assertEquals('Approved', data.get('carrierAppointmentStatus'));
        System.assertEquals('In Progress', data.get('previousStatus'));
        List<Object> states = (List<Object>) data.get('states');
        System.assertEquals(2, states.size());
        System.assertNotEquals(null, data.get('changedAt'));
    }

    @IsTest
    static void build_nullOld_previousStatusNull() {
        Appointment__c newAppt = new Appointment__c(Carrier_Appointment_Status__c = 'Approved', State__c = 'GA');
        Map<String, Object> payload = new RI_ApptCallbackPayloadBuilder().build(null, newAppt, new Callback__c());
        Map<String, Object> data = (Map<String, Object>) payload.get('data');
        System.assertEquals(null, data.get('previousStatus'));
    }

    @IsTest
    static void signature_hmacHexStableAndKeyed() {
        String body = '{"a":1}';
        String sig1 = RI_CallbackSignature.hmacHex(body, 'secret');
        String sig2 = RI_CallbackSignature.hmacHex(body, 'secret');
        String sig3 = RI_CallbackSignature.hmacHex(body, 'different');
        System.assertEquals(sig1, sig2, 'deterministic for same body+secret');
        System.assertNotEquals(sig1, sig3, 'changes with the secret');
        System.assertEquals(64, sig1.length(), 'SHA-256 hex is 64 chars');
    }

    @IsTest
    static void signature_blankSecret_null() {
        System.assertEquals(null, RI_CallbackSignature.hmacHex('{}', ''));
    }
}
