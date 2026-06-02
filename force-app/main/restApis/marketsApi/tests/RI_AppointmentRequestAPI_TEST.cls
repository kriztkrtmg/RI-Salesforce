/**
 * @description Endpoint tests for POST /api/v1/markets/appointment-requests
 *              (RI_AppointmentRequestAPI). Mirrors RI_MarketsCarriersSearchAPI_TEST:
 *              RestContext setup + status-code assertions. Covers 201 happy path
 *              (companion appointment + callback subscription), 400 / 404 / 409 / 422
 *              error paths, and the 200 idempotent replay.
 *
 *              Every test defensively skips when the appointment-request schema is not
 *              present so the suite stays deployable ahead of the migration.
 */
@IsTest
private class RI_AppointmentRequestAPI_TEST {
    private static Map<String, Object> invoke(String bodyJson) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestURI = '/api/v1/markets/appointment-requests';
        if (bodyJson != null) {
            req.requestBody = Blob.valueOf(bodyJson);
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();

        RI_AppointmentRequestAPI.doPost();

        return (Map<String, Object>) JSON.deserializeUntyped(RestContext.response.responseBody.toString());
    }

    @IsTest
    static void doPost_happyPath_returns201WithAppointmentAndCallback() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;

        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'demo-agent-001');
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'demo-agent-001',
            carrier.Id
        );

        Test.startTest();
        Map<String, Object> resp = invoke(JSON.serialize(body));
        Test.stopTest();

        System.assertEquals(201, RestContext.response.statusCode, 'fresh create should be 201');
        Map<String, Object> data = (Map<String, Object>) resp.get('data');
        System.assertNotEquals(null, data.get('id'), 'request id present');
        Map<String, Object> appt = (Map<String, Object>) data.get('appointment');
        System.assertNotEquals(null, appt, 'companion appointment present in payload');
        System.assertNotEquals(null, appt.get('id'), 'appointment id present');

        List<Callback__c> callbacks = [
            SELECT Id, Target_Object__c, Event_Type__c, Callback_URL__c
            FROM Callback__c
            WHERE Target_Record_Id__c = :(String) appt.get('id')
        ];
        System.assertEquals(1, callbacks.size(), 'one callback subscription created');
        System.assertEquals('appointment.status_changed', callbacks[0].Event_Type__c);
    }

    @IsTest
    static void doPost_missingBody_returns400() {
        Test.startTest();
        invoke(null);
        Test.stopTest();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_malformedJson_returns400() {
        Test.startTest();
        invoke('{not json');
        Test.stopTest();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_missingSource_returns400() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'demo-agent-001',
            carrier.Id
        );
        body.remove('source');

        Test.startTest();
        invoke(JSON.serialize(body));
        Test.stopTest();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_badStateCode_returns400() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'demo-agent-001',
            carrier.Id
        );
        body.put('statesAppliedFor', new List<String>{ 'ZZ' });

        Test.startTest();
        invoke(JSON.serialize(body));
        Test.stopTest();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_emptyLobs_returns400() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'demo-agent-001',
            carrier.Id
        );
        body.put('targetLOBs', new List<String>{});

        Test.startTest();
        invoke(JSON.serialize(body));
        Test.stopTest();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_nonHttpsCallback_returns400() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'demo-agent-001',
            carrier.Id
        );
        body.put('statusCallbackUrl', 'http://insecure.example.com/hook');

        Test.startTest();
        invoke(JSON.serialize(body));
        Test.stopTest();
        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_negativePolicies_returns422() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'demo-agent-001',
            carrier.Id
        );
        body.put('expectedPoliciesBoundPerMonth', -1);

        Test.startTest();
        invoke(JSON.serialize(body));
        Test.stopTest();
        System.assertEquals(422, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_agentNotFound_returns404() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'no-such-agent',
            carrier.Id
        );

        Test.startTest();
        invoke(JSON.serialize(body));
        Test.stopTest();
        System.assertEquals(404, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_carrierNotFound_returns404() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'demo-agent-001');
        // A real Account Id shape that does not resolve to a visible carrier: use an agent account.
        Account someAccount = RI_MarketsApiTestDataFactory.insertAgent('Agent Two', 'demo-agent-002');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'demo-agent-001',
            someAccount.Id
        );

        Test.startTest();
        invoke(JSON.serialize(body));
        Test.stopTest();
        System.assertEquals(404, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_idempotentReplay_sameKeySameBody_returns200() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'demo-agent-001');
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'demo-agent-001',
            carrier.Id
        );
        body.put('externalRequestId', 'ah-req-replay-001');
        String json = JSON.serialize(body);

        Test.startTest();
        Map<String, Object> first = invoke(json);
        Integer firstStatus = RestContext.response.statusCode;
        Map<String, Object> second = invoke(json);
        Integer secondStatus = RestContext.response.statusCode;
        Test.stopTest();

        System.assertEquals(201, firstStatus, 'first call creates');
        System.assertEquals(200, secondStatus, 'replay returns 200');
        Map<String, Object> firstData = (Map<String, Object>) first.get('data');
        Map<String, Object> secondData = (Map<String, Object>) second.get('data');
        System.assertEquals(firstData.get('id'), secondData.get('id'), 'replay returns same record');
        System.assertEquals(1, [SELECT COUNT() FROM Request__c], 'no duplicate request created');
    }

    @IsTest
    static void doPost_sameKeyDifferentBody_returns409() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'demo-agent-001');
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody(
            'Agency Height',
            'demo-agent-001',
            carrier.Id
        );
        body.put('externalRequestId', 'ah-req-conflict-001');

        Test.startTest();
        invoke(JSON.serialize(body));
        Integer firstStatus = RestContext.response.statusCode;
        body.put('expectedPoliciesBoundPerMonth', 99); // change the body, reuse the key
        invoke(JSON.serialize(body));
        Integer secondStatus = RestContext.response.statusCode;
        Test.stopTest();

        System.assertEquals(201, firstStatus, 'first call creates');
        System.assertEquals(409, secondStatus, 'reused key with different body conflicts');
    }
}
