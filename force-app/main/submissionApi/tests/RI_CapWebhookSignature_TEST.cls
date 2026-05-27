@IsTest
private class RI_CapWebhookSignature_TEST {
    @IsTest
    static void hmacHexIsDeterministic() {
        // Two calls with the same secret + message must produce identical output.
        String a = RI_CapWebhookSignature.hmacHex('shhh', 'hello');
        String b = RI_CapWebhookSignature.hmacHex('shhh', 'hello');
        System.assertEquals(a, b);
        // HMAC-SHA256 hex is 64 characters.
        System.assertEquals(64, a.length(), 'hex(HMAC-SHA256) should be 64 chars');
    }

    @IsTest
    static void differentMessagesProduceDifferentSignatures() {
        String a = RI_CapWebhookSignature.hmacHex('shhh', 'hello');
        String b = RI_CapWebhookSignature.hmacHex('shhh', 'hellp');
        System.assertNotEquals(a, b);
    }

    @IsTest
    static void differentSecretsProduceDifferentSignatures() {
        String a = RI_CapWebhookSignature.hmacHex('shhh-1', 'hello');
        String b = RI_CapWebhookSignature.hmacHex('shhh-2', 'hello');
        System.assertNotEquals(a, b);
    }

    @IsTest
    static void headerEmbedsTimestampAndV1() {
        String h = RI_CapWebhookSignature.header('shhh', '{"x":1}', 1700000000000L);
        System.assert(h.startsWith('t=1700000000000,v1='), 'header format mismatch: ' + h);
        // The v1= portion is the HMAC of "1700000000000.{\"x\":1}".
        String expected = RI_CapWebhookSignature.hmacHex('shhh', '1700000000000.{"x":1}');
        System.assert(h.endsWith(',v1=' + expected), 'hex tail mismatch: ' + h);
    }

    @IsTest
    static void headerReturnsNullWhenSecretBlank() {
        System.assertEquals(null, RI_CapWebhookSignature.header(null, '{}', 1L));
        System.assertEquals(null, RI_CapWebhookSignature.header('', '{}', 1L));
        System.assertEquals(null, RI_CapWebhookSignature.header('   ', '{}', 1L));
    }

    @IsTest
    static void headerHandlesNullBody() {
        // Null body should be treated as empty string for signing.
        String h = RI_CapWebhookSignature.header('shhh', null, 42L);
        String expected = RI_CapWebhookSignature.hmacHex('shhh', '42.');
        System.assertEquals('t=42,v1=' + expected, h);
    }
}
