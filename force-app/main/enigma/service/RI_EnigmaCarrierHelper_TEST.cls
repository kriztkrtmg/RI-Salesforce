@isTest
private class RI_EnigmaCarrierHelper_TEST {
    @testSetup
    static void setupTestData() {
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;
        User testUser = RI_TestUtility.createUser('Test', 'User', profileId);
        testUser.Username = 'test.user.carrier.helper' + System.now().millisecond() + Math.random() + '@yopmail.com';
        testUser.Email = 'test.user.carrier.helper' + System.now().millisecond() + Math.random() + '@yopmail.com';
        testUser.Id = null; // Reset ID to allow insert
        insert testUser;

        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Set logo and portal URL fields
            Account testCarrier = RI_TestUtility.createCarrierAccount('Stillwater');
            testCarrier.VRNA__Company_Logo_URL__c = 'https://logo.example.com/logo.png';
            testCarrier.Carrier_Portal_URL__c = 'https://portal.example.com';
            insert testCarrier;

            Carrier_Attribute__c carrierAttr1 = RI_TestUtility.createCarrierAttribute(
                testCarrier.Id,
                'STILLWATER',
                'Homeowners',
                'GA'
            );
            Carrier_Attribute__c carrierAttr2 = RI_TestUtility.createCarrierAttribute(
                testCarrier.Id,
                'STILLWATER',
                'Personal Auto',
                'FL'
            );
            insert new List<Carrier_Attribute__c>{ carrierAttr1, carrierAttr2 };

            Agent_Carrier_Credential__c credential1 = RI_TestUtility.createAgentCarrierCredential(
                testUser.Id,
                'STILLWATER',
                'Test Carrier',
                'GA',
                'Homeowners',
                'Test Subcode'
            );
            insert credential1;
        }
    }

    @isTest
    static void testInitializeFilterIfNull() {
        RI_CarrierAttributeFilter filter = null;
        filter = RI_EnigmaCarrierHelper.initializeFilterIfNull(filter);
        System.assertNotEquals(null, filter, 'Filter should be initialized');
        System.assertEquals('true', filter.raterAvailable, 'Default raterAvailable should be true');
    }

    @isTest
    static void testFetchCarrierAttributes() {
        RI_CarrierAttributeFilter filter = new RI_CarrierAttributeFilter();
        filter.raterAvailable = 'true';
        List<Carrier_Attribute__c> attrs = RI_EnigmaCarrierHelper.fetchCarrierAttributes(filter);
        System.assert(attrs != null, 'Should return a list');
        System.assert(attrs.size() > 0, 'Should return at least one carrier attribute');
    }

    @isTest
    static void testGetExistingAgentCredentialCarrierCodes() {
        User testUser = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User'];
        Set<String> codes = RI_EnigmaCarrierHelper.getExistingAgentCredentialCarrierCodes(testUser.Id);
        System.assert(codes.contains('STILLWATER'), 'Should contain the carrier code for the test credential');
    }

    @isTest
    static void testGroupCarriersByCode() {
        List<Carrier_Attribute__c> attrs = getCarrierAttributes();
        Map<String, List<Carrier_Attribute__c>> grouped = RI_EnigmaCarrierHelper.groupCarriersByCode(attrs);
        System.assert(grouped.containsKey('STILLWATER'), 'Should group by carrier code');
        System.assertEquals(2, grouped.get('STILLWATER').size(), 'Should have two attributes for the code');
    }

    @isTest
    static void testBuildCarrierResults() {
        List<Carrier_Attribute__c> attrs = getCarrierAttributes();
        Map<String, List<Carrier_Attribute__c>> grouped = RI_EnigmaCarrierHelper.groupCarriersByCode(attrs);
        Set<String> codes = new Set<String>{ 'STILLWATER' };
        List<RI_EnigmaRaterEnabledCarrier> results = RI_EnigmaCarrierHelper.buildCarrierResults(grouped, codes);
        System.assert(results.size() == 1, 'Should build one carrier result');
        System.assertEquals('STILLWATER', results[0].carrierCode, 'Carrier code should match');
        System.assert(results[0].atLeastOneCredentialRecordSaved, 'Should have credential record saved');
    }

    @isTest
    static void testBuildCarrierFromAttributes() {
        List<Carrier_Attribute__c> attrs = getCarrierAttributes();
        Set<String> codes = new Set<String>{ 'STILLWATER' };
        RI_EnigmaRaterEnabledCarrier carrier = RI_EnigmaCarrierHelper.buildCarrierFromAttributes(attrs, codes);
        System.assertEquals('STILLWATER', carrier.carrierCode, 'Carrier code should match');
        System.assert(carrier.policyTypes.size() > 0, 'Should have policy types');
        System.assert(carrier.states.size() > 0, 'Should have states');
        System.assert(carrier.stateToPolicyTypes.keySet().size() > 0, 'Should have state to policy types mapping');
    }

    @isTest
    static void testSetBasicCarrierProperties() {
        List<Carrier_Attribute__c> attrs = getCarrierAttributes();
        Carrier_Attribute__c firstAttr = attrs[0];
        Set<String> codes = new Set<String>{ 'STILLWATER' };
        RI_EnigmaRaterEnabledCarrier carrier = new RI_EnigmaRaterEnabledCarrier();
        RI_EnigmaCarrierHelper.setBasicCarrierProperties(carrier, firstAttr, codes);
        System.assertEquals('STILLWATER', carrier.carrierCode, 'Carrier code should match');
        System.assert(carrier.atLeastOneCredentialRecordSaved, 'Should have credential record saved');
    }

    @isTest
    static void testBuildStateToPolicyTypesMap() {
        List<Carrier_Attribute__c> attrs = getCarrierAttributes();
        Map<String, Set<String>> stateToPolicyTypes = RI_EnigmaCarrierHelper.buildStateToPolicyTypesMap(attrs);
        System.assert(stateToPolicyTypes.containsKey('GA'), 'Should contain GA state');
        System.assert(stateToPolicyTypes.containsKey('FL'), 'Should contain FL state');
    }

    @isTest
    static void testSetPolicyTypesAndStates() {
        RI_EnigmaRaterEnabledCarrier carrier = new RI_EnigmaRaterEnabledCarrier();
        Map<String, Set<String>> stateToPolicyTypes = new Map<String, Set<String>>{
            'GA' => new Set<String>{ 'Homeowners' },
            'FL' => new Set<String>{ 'Personal Auto' }
        };
        RI_EnigmaCarrierHelper.setPolicyTypesAndStates(carrier, stateToPolicyTypes);
        System.assert(carrier.policyTypes.contains('Homeowners'), 'Should contain Homeowners policy type');
        System.assert(carrier.states.contains('GA'), 'Should contain GA state');
        System.assert(carrier.stateToPolicyTypes.containsKey('FL'), 'Should contain FL in state to policy types');
    }

    static List<Carrier_Attribute__c> getCarrierAttributes() {
        return [
            SELECT
                Id,
                Carrier__c,
                Carrier__r.VRNA__Company_Logo_URL__c,
                Carrier__r.Carrier_Portal_URL__c,
                Carrier_Name__c,
                Quoting_Carrier_Code__c,
                Quoting_Portal_URL__c,
                Appointed_LOBs__c,
                State__c
            FROM Carrier_Attribute__c
            WHERE Carrier__c != NULL AND Source__c = 'Renegade'
            LIMIT 500
        ];
    }
}
