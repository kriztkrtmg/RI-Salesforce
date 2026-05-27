@IsTest
private class RI_CapUnderwritingService_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    @IsTest
    static void persistReturnsNullWhenInputIsNull() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Test.startTest();
            Id result = RI_CapUnderwritingService.persist(null, null);
            Test.stopTest();
            System.assertEquals(null, result, 'null input should return null id');
        }
    }

    @IsTest
    static void persistReturnsNullWhenInputIsEmpty() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Test.startTest();
            Id result = RI_CapUnderwritingService.persist(new Map<String, Object>(), null);
            Test.stopTest();
            System.assertEquals(null, result, 'empty map should return null id');
        }
    }

    @IsTest
    static void persistThenLoadRoundTripsAllKeys() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account acct = new Account(Name = 'UW Test', Legacy_AccountId__c = 'acc-uw-1');
            insert acct;

            Map<String, Object> input = new Map<String, Object>{
                'priorLossOrClaim5yr' => false,
                'coverageDisruption3yr' => true,
                'lapseDays' => 30,
                'policyType' => 'home'
            };

            Test.startTest();
            Id disclosureId = RI_CapUnderwritingService.persist(input, acct.Id);
            Map<String, String> loaded = RI_CapUnderwritingService.load(disclosureId);
            Test.stopTest();

            System.assertNotEquals(null, disclosureId, 'disclosure should be created');
            System.assertNotEquals(null, loaded, 'load should return a map');
            System.assertEquals(4, loaded.size(), 'all 4 keys should round-trip');
            System.assertEquals('false', loaded.get('priorLossOrClaim5yr'), 'boolean false serialized as text');
            System.assertEquals('true', loaded.get('coverageDisruption3yr'), 'boolean true serialized as text');
            System.assertEquals('30', loaded.get('lapseDays'), 'number serialized as text');
            System.assertEquals('home', loaded.get('policyType'), 'string preserved verbatim');
        }
    }

    @IsTest
    static void loadReturnsNullWhenDisclosureIdIsNull() {
        Test.startTest();
        Map<String, String> result = RI_CapUnderwritingService.load(null);
        Test.stopTest();
        System.assertEquals(null, result, 'null disclosure id should return null');
    }

    @IsTest
    static void loadReturnsNullWhenNoAttributesExist() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Underwriting_Disclosure__c empty = new Underwriting_Disclosure__c();
            insert empty;

            Test.startTest();
            Map<String, String> result = RI_CapUnderwritingService.load(empty.Id);
            Test.stopTest();

            System.assertEquals(null, result, 'disclosure with no attributes should return null');
        }
    }

    @IsTest
    static void persistSkipsBlankKeys() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account acct = new Account(Name = 'UW Blank', Legacy_AccountId__c = 'acc-uw-blank');
            insert acct;

            Map<String, Object> input = new Map<String, Object>{ '' => 'shouldBeSkipped', 'kept' => 'value' };

            Test.startTest();
            Id disclosureId = RI_CapUnderwritingService.persist(input, acct.Id);
            Test.stopTest();

            Map<String, String> loaded = RI_CapUnderwritingService.load(disclosureId);
            System.assertEquals(1, loaded.size(), 'blank key should be skipped');
            System.assertEquals('value', loaded.get('kept'));
        }
    }
}
