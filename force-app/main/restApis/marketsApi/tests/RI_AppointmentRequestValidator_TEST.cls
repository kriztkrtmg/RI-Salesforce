/**
 * @description Unit tests for RI_AppointmentRequestValidator. Pure validation — no DML/SOQL —
 *              so these run regardless of org schema. Each negative case asserts the carried
 *              HTTP code on the thrown RI_ApiRequestValidator.ValidationException.
 */
@IsTest
private class RI_AppointmentRequestValidator_TEST {
    // A syntactically valid 18-char Account Id (001 prefix) for shape-only checks.
    private static final String VALID_ACCOUNT_ID = '001000000000001AAA';

    private static RI_AppointmentRequestCreateDTO validBody() {
        RI_AppointmentRequestCreateDTO dto = new RI_AppointmentRequestCreateDTO();
        dto.source = 'Agency Height';
        dto.agentId = 'demo-agent-001';
        dto.carrierId = VALID_ACCOUNT_ID;
        dto.statesAppliedFor = new List<String>{ 'GA', 'FL' };
        dto.targetLOBs = new List<String>{ 'Business Automobile' };
        dto.whyDoYouNeedThisCarrier = 'Need a BAP market.';
        dto.typeOfTargetClient = 'Small fleets';
        dto.targetingSpecificAreas = 'Atlanta';
        dto.expectedPoliciesBoundPerMonth = 8;
        dto.statusCallbackUrl = 'https://api.agencyheight.com/hook';
        dto.externalRequestId = 'ah-req-001';
        return dto;
    }

    private static Integer codeOf(RI_AppointmentRequestCreateDTO dto) {
        try {
            RI_AppointmentRequestValidator.validate(dto);
            return 0;
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            return ve.httpCode;
        }
    }

    @IsTest
    static void validate_happyPath_noThrow() {
        Test.startTest();
        RI_AppointmentRequestValidator.validate(validBody());
        Test.stopTest();
        System.assert(true, 'valid body passes');
    }

    @IsTest
    static void validate_badSource_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.source = 'Bogus';
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_blankAgent_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.agentId = '   ';
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_badCarrierId_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.carrierId = 'not-an-id';
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_emptyStates_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.statesAppliedFor = new List<String>{};
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_badState_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.statesAppliedFor = new List<String>{ 'GA', 'ZZ' };
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_emptyLobs_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.targetLOBs = new List<String>{};
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_blankLob_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.targetLOBs = new List<String>{ 'Homeowners', '' };
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_blankWhy_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.whyDoYouNeedThisCarrier = '';
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_tooLongShortText_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.typeOfTargetClient = 'x'.repeat(141);
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_missingExpectedPolicies_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.expectedPoliciesBoundPerMonth = null;
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_negativeExpectedPolicies_422() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.expectedPoliciesBoundPerMonth = -5;
        System.assertEquals(422, codeOf(dto));
    }

    @IsTest
    static void validate_nonHttpsCallback_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.statusCallbackUrl = 'http://example.com/hook';
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_tooLongCallback_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.statusCallbackUrl = 'https://example.com/' + 'a'.repeat(260);
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_tooLongExternalRequestId_400() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.externalRequestId = 'x'.repeat(65);
        System.assertEquals(400, codeOf(dto));
    }

    @IsTest
    static void validate_blankExternalRequestId_allowed() {
        RI_AppointmentRequestCreateDTO dto = validBody();
        dto.externalRequestId = null;
        System.assertEquals(0, codeOf(dto), 'omitted idempotency key is allowed');
    }
}
