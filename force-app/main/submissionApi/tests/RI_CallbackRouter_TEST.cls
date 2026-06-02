@IsTest
private class RI_CallbackRouter_TEST {
    private static RI_Callback_Source_Routing__mdt row(String source, String nc, Boolean active) {
        return new RI_Callback_Source_Routing__mdt(
            DeveloperName = source.replace('.', '_'),
            MasterLabel = source,
            Source__c = source,
            Named_Credential__c = nc,
            Active__c = active
        );
    }

    @IsTest
    static void resolvesActiveSourceToNamedCredential() {
        RI_CallbackRouter.overrideCache(
            new Map<String, RI_Callback_Source_Routing__mdt>{
                'agency_height' => row('agency_height', 'Agency_Height_Webhook', true)
            }
        );
        System.assertEquals('Agency_Height_Webhook', RI_CallbackRouter.resolveByPartnerSource('agency_height'));
    }

    @IsTest
    static void lookupIsCaseInsensitive() {
        RI_CallbackRouter.overrideCache(
            new Map<String, RI_Callback_Source_Routing__mdt>{
                'agency_height' => row('agency_height', 'Agency_Height_Webhook', true)
            }
        );
        System.assertEquals(
            'Agency_Height_Webhook',
            RI_CallbackRouter.resolveByPartnerSource('AGENCY_HEIGHT'),
            'caller may send any casing'
        );
    }

    @IsTest
    static void inactiveRowReturnsNull() {
        RI_CallbackRouter.overrideCache(
            new Map<String, RI_Callback_Source_Routing__mdt>{
                'agency_height' => row('agency_height', 'Agency_Height_Webhook', false)
            }
        );
        System.assertEquals(null, RI_CallbackRouter.resolveByPartnerSource('agency_height'));
    }

    @IsTest
    static void missingSourceReturnsNull() {
        RI_CallbackRouter.overrideCache(new Map<String, RI_Callback_Source_Routing__mdt>());
        // Per spec: no row → null → dispatcher fires without an auth header.
        System.assertEquals(null, RI_CallbackRouter.resolveByPartnerSource('unmapped_partner'));
    }

    @IsTest
    static void blankInputReturnsNull() {
        RI_CallbackRouter.overrideCache(
            new Map<String, RI_Callback_Source_Routing__mdt>{
                'agency_height' => row('agency_height', 'Agency_Height_Webhook', true)
            }
        );
        System.assertEquals(null, RI_CallbackRouter.resolveByPartnerSource(null));
        System.assertEquals(null, RI_CallbackRouter.resolveByPartnerSource(''));
        System.assertEquals(null, RI_CallbackRouter.resolveByPartnerSource('   '));
    }

    @IsTest
    static void primeCacheLoadsFromOrgMetadata() {
        // No overrideCache — exercises the SOQL primeCache() branch. There
        // are no seed rows for RI_Callback_Source_Routing__mdt (admin populates
        // per partner), so the lookup should return null but the primeCache
        // SOQL path still executes for coverage.
        System.assertEquals(null, RI_CallbackRouter.resolveByPartnerSource('agency_height'));
    }

    @IsTest
    static void rowWithBlankNamedCredentialReturnsNull() {
        // Misconfigured CMT (active but no NC value) is treated the same as
        // "no mapping" — caller falls back to a no-auth callout.
        RI_CallbackRouter.overrideCache(
            new Map<String, RI_Callback_Source_Routing__mdt>{ 'agency_height' => row('agency_height', '', true) }
        );
        System.assertEquals(null, RI_CallbackRouter.resolveByPartnerSource('agency_height'));
    }
}
