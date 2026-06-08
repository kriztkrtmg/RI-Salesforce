/**
 * @description Tests for RI_AppointmentRequestService: create result shape, companion-appointment
 *              re-query, callback registration, and the 404 agent/carrier paths. Also exercises
 *              RI_AppointmentRequestCreateDTO.parse and RI_AppointmentRequestResponseDTO.
 *              Defensively skips without the appointment schema.
 */
@IsTest
private class RI_AppointmentRequestService_TEST {
    private static RI_AppointmentRequestCreateDTO dtoFor(Id carrierId, String agentId) {
        Map<String, Object> body = RI_MarketsApiTestDataFactory.buildRequestBody('Agency Height', agentId, carrierId);
        return RI_AppointmentRequestCreateDTO.parse(JSON.serialize(body));
    }

    @IsTest
    static void create_buildsResponseAppointmentAndCallback() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;

        // Agent has an AH_User_Id__c, so the Request_Appointment_Pre_Validation flow is bypassed
        // (external Agency Height agents are not expected to have Renegade appetite / NIPR licenses).
        RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'demo-agent-001');
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        RI_AppointmentRequestCreateDTO dto = dtoFor(carrier.Id, 'demo-agent-001');
        String rawBody = JSON.serialize(
            RI_MarketsApiTestDataFactory.buildRequestBody('Agency Height', 'demo-agent-001', carrier.Id)
        );

        Test.startTest();
        RI_AppointmentRequestService.CreateResult result = RI_AppointmentRequestService.createAppointmentRequest(
            dto,
            rawBody
        );
        Test.stopTest();

        System.assertEquals(false, result.isReplay, 'fresh create');
        System.assertNotEquals(null, result.data.id, 'request id set');
        System.assertEquals('ACME Mutual', result.data.carrier.name);
        System.assertEquals('demo-agent-001', result.data.agent.ahUserId);
        System.assertNotEquals(null, result.data.appointment, 'companion appointment present');
        System.assertEquals(2, result.data.appointment.states.size(), 'states split from multipicklist');
        System.assertNotEquals(null, result.data.links.self);
        System.assertNotEquals(null, result.data.links.appointment);

        System.assertEquals(1, [SELECT COUNT() FROM Callback__c], 'one callback registered');
        Request__c req = [SELECT Creation_Source__c, Source__c FROM Request__c LIMIT 1];
        System.assertEquals('External API', req.Creation_Source__c);
        System.assertEquals('Agency Height', req.Source__c);
    }

    @IsTest
    static void create_agentNotFound_throws404() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('ACME Mutual');
        RI_AppointmentRequestCreateDTO dto = dtoFor(carrier.Id, 'no-agent');

        Integer code = 0;
        Test.startTest();
        try {
            RI_AppointmentRequestService.createAppointmentRequest(dto, JSON.serialize(dto));
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            code = ve.httpCode;
        }
        Test.stopTest();
        System.assertEquals(RI_ApiErrorCode.NOT_FOUND, code);
    }

    @IsTest
    static void create_carrierNotVisible_throws404() {
        if (!RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent())
            return;
        RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'demo-agent-001');
        Account hiddenCarrier = RI_MarketsApiTestDataFactory.insertCarrier('Hidden Co');
        hiddenCarrier.Agent_Visibility__c = false;
        update hiddenCarrier;
        RI_AppointmentRequestCreateDTO dto = dtoFor(hiddenCarrier.Id, 'demo-agent-001');

        Integer code = 0;
        Test.startTest();
        try {
            RI_AppointmentRequestService.createAppointmentRequest(dto, JSON.serialize(dto));
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            code = ve.httpCode;
        }
        Test.stopTest();
        System.assertEquals(RI_ApiErrorCode.NOT_FOUND, code, 'carrier with Agent_Visibility__c=false is 404');
    }

    @IsTest
    static void parse_blankBody_returnsEmptyDto() {
        RI_AppointmentRequestCreateDTO dto = RI_AppointmentRequestCreateDTO.parse('');
        System.assertNotEquals(null, dto);
        System.assertEquals(null, dto.source);
    }
}
