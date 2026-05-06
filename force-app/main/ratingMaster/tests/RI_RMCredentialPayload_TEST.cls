@IsTest
private class RI_RMCredentialPayload_TEST {
    @IsTest
    static void allFieldsRoundTrip() {
        RI_RMCredentialPayload p = new RI_RMCredentialPayload();
        p.recordId = '001000000000001AAA';
        p.carrierCode = RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS;
        p.carrierName = 'Travelers';
        p.state = RI_RMTestDataFactory.DEFAULT_STATE;
        p.policyType = RI_RMTestDataFactory.POLICY_TYPE_HOME;
        p.username = 'tester';
        p.password = 'p';
        p.subcode = 'X';
        p.subcodeLabel = 'Agent ID';

        String payload = JSON.serialize(p);
        RI_RMCredentialPayload back = (RI_RMCredentialPayload) JSON.deserialize(
            payload, RI_RMCredentialPayload.class
        );
        System.assertEquals(RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS, back.carrierCode);
        System.assertEquals(RI_RMTestDataFactory.DEFAULT_STATE, back.state);
        System.assertEquals(RI_RMTestDataFactory.POLICY_TYPE_HOME, back.policyType);
        System.assertEquals('tester', back.username);
    }
}
