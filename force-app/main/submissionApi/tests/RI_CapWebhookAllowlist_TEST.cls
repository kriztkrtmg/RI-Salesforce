@IsTest
private class RI_CapWebhookAllowlist_TEST {
    private static CAP_Webhook_Endpoint__mdt row(String host, Boolean active) {
        return new CAP_Webhook_Endpoint__mdt(
            DeveloperName = 'Row_' + host.replace('.', '_'),
            MasterLabel = host,
            Hostname__c = host,
            Active__c = active,
            Signing_Secret__c = 'secret-' + host,
            Max_Attempts__c = 5
        );
    }

    @IsTest
    static void httpsHostIsAllowed() {
        RI_CapWebhookAllowlist.overrideCache(
            new Map<String, CAP_Webhook_Endpoint__mdt>{ 'partner.example.com' => row('partner.example.com', true) }
        );
        System.assertEquals(true, RI_CapWebhookAllowlist.isAllowed('https://partner.example.com/webhook'));
    }

    @IsTest
    static void hostIsLowerCased() {
        RI_CapWebhookAllowlist.overrideCache(
            new Map<String, CAP_Webhook_Endpoint__mdt>{ 'partner.example.com' => row('partner.example.com', true) }
        );
        System.assertEquals(
            true,
            RI_CapWebhookAllowlist.isAllowed('https://Partner.Example.COM/webhook'),
            'host comparison should be case-insensitive'
        );
    }

    @IsTest
    static void portIsStrippedBeforeMatch() {
        RI_CapWebhookAllowlist.overrideCache(
            new Map<String, CAP_Webhook_Endpoint__mdt>{ 'partner.example.com' => row('partner.example.com', true) }
        );
        System.assertEquals(true, RI_CapWebhookAllowlist.isAllowed('https://partner.example.com:8443/webhook'));
    }

    @IsTest
    static void httpUrlIsRejected() {
        RI_CapWebhookAllowlist.overrideCache(
            new Map<String, CAP_Webhook_Endpoint__mdt>{ 'partner.example.com' => row('partner.example.com', true) }
        );
        System.assertEquals(
            false,
            RI_CapWebhookAllowlist.isAllowed('http://partner.example.com/webhook'),
            'plaintext HTTP must never be allowed'
        );
    }

    @IsTest
    static void inactiveRowIsRejected() {
        RI_CapWebhookAllowlist.overrideCache(
            new Map<String, CAP_Webhook_Endpoint__mdt>{ 'partner.example.com' => row('partner.example.com', false) }
        );
        System.assertEquals(false, RI_CapWebhookAllowlist.isAllowed('https://partner.example.com/webhook'));
    }

    @IsTest
    static void unknownHostIsRejected() {
        RI_CapWebhookAllowlist.overrideCache(
            new Map<String, CAP_Webhook_Endpoint__mdt>{ 'partner.example.com' => row('partner.example.com', true) }
        );
        System.assertEquals(false, RI_CapWebhookAllowlist.isAllowed('https://stranger.example.com/webhook'));
    }

    @IsTest
    static void blankUrlIsRejected() {
        System.assertEquals(false, RI_CapWebhookAllowlist.isAllowed(null));
        System.assertEquals(false, RI_CapWebhookAllowlist.isAllowed(''));
        System.assertEquals(false, RI_CapWebhookAllowlist.isAllowed('   '));
    }

    @IsTest
    static void resolveReturnsRowWithFields() {
        CAP_Webhook_Endpoint__mdt seeded = row('partner.example.com', true);
        RI_CapWebhookAllowlist.overrideCache(
            new Map<String, CAP_Webhook_Endpoint__mdt>{ 'partner.example.com' => seeded }
        );
        CAP_Webhook_Endpoint__mdt out = RI_CapWebhookAllowlist.resolve('https://partner.example.com/x');
        System.assertNotEquals(null, out);
        System.assertEquals('secret-partner.example.com', out.Signing_Secret__c);
        System.assertEquals(5, out.Max_Attempts__c);
    }

    @IsTest
    static void extractHostStripsUserInfoAndQuery() {
        System.assertEquals(
            'partner.example.com',
            RI_CapWebhookAllowlist.extractHost('https://user:pass@partner.example.com/path?x=1#frag')
        );
    }
}
