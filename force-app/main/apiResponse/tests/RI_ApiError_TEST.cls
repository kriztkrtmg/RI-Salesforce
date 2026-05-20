@IsTest
private class RI_ApiError_TEST {
    @IsTest
    static void exceptionConstructorCapturesTypeAndMessage() {
        try {
            throw new CalloutException('boom');
        } catch (Exception e) {
            RI_ApiError err = new RI_ApiError(e);
            System.assertEquals('boom', err.getMessage());
            System.assertEquals('System.CalloutException', err.getType());
            System.assertNotEquals(null, err.getStacktrace());
        }
    }

    @IsTest
    static void structuredConstructorCapturesCodeMessageFields() {
        // Phase 3 (ADR-007): the new structured-error constructor used by the
        // Submission API validator.
        RI_ApiError err = new RI_ApiError(
            'MISSING_REQUIRED_FIELD',
            'account.firstName is required',
            new List<String>{ 'account.firstName' }
        );
        System.assertEquals('MISSING_REQUIRED_FIELD', err.getCode());
        System.assertEquals('account.firstName is required', err.getMessage());
        System.assertEquals(1, err.getFields().size());
        System.assertEquals('account.firstName', err.getFields()[0]);
    }

    @IsTest
    static void structuredConstructorTreatsNullFieldsAsEmpty() {
        RI_ApiError err = new RI_ApiError('CODE', 'msg', (List<String>) null);
        System.assertNotEquals(null, err.getFields());
        System.assertEquals(0, err.getFields().size());
    }

    @IsTest
    static void serializesStructuredErrorAsJson() {
        RI_ApiError err = new RI_ApiError(
            'DUPLICATE_IN_REQUEST',
            'two vehicles share the same VIN',
            new List<String>{ 'policies[0].vehicles[1].vin' }
        );
        String json = JSON.serialize(err);
        System.assert(json.contains('"code":"DUPLICATE_IN_REQUEST"'), json);
        System.assert(json.contains('"message":"two vehicles share the same VIN"'), json);
        System.assert(json.contains('policies[0].vehicles[1].vin'), json);
    }
}
