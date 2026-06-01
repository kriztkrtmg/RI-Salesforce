@IsTest
private class RI_CarrierAttributeController_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test carrier accounts
        Account carrierAccount1 = RI_TestUtility.createCarrierAccount('Test Carrier 1');
        carrierAccount1.Carrier_Portal_URL__c = 'https://carrier1.com';

        Account carrierAccount2 = RI_TestUtility.createCarrierAccount('Test Carrier 2');
        carrierAccount2.Carrier_Portal_URL__c = 'https://carrier2.com';

        insert new List<Account>{ carrierAccount1, carrierAccount2 };

        // Create carrier attributes using utility method
        Carrier_Attribute__c carrierAttr1 = RI_TestUtility.createCarrierAttribute(
            carrierAccount1.Id,
            'STILLWATER',
            'Personal Auto',
            'GA'
        );
        carrierAttr1.Rating__c = 'Accepting';
        carrierAttr1.Rater_Available__c = true;
        carrierAttr1.Tags__c = 'Test Qualifier';
        carrierAttr1.Commission_Percent__c = '15%';

        Carrier_Attribute__c carrierAttr2 = RI_TestUtility.createCarrierAttribute(
            carrierAccount2.Id,
            'STILLWATER',
            'Homeowners',
            'FL'
        );
        carrierAttr2.Rating__c = 'Not Accepting';
        carrierAttr2.Rater_Available__c = false;
        carrierAttr2.Tags__c = 'Test Qualifier 2';
        carrierAttr2.Commission_Percent__c = '12.5%';

        insert new List<Carrier_Attribute__c>{ carrierAttr1, carrierAttr2 };
    }

    @IsTest
    static void testGetCarrierAttributesWithFilter() {
        RI_CarrierAttributeFilter filter = new RI_CarrierAttributeFilter();
        filter.state = 'GA';
        filter.lob = 'Personal Auto';
        filter.raterAvailable = 'true';
        filter.additionalQualifier = 'Test Qualifier';

        Test.startTest();
        List<Carrier_Attribute__c> results = RI_CarrierAttributeController.getCarrierAttributes(filter);
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return one carrier attribute matching the filter');
        System.assertEquals('GA', results[0].State__c, 'State should match filter');
        System.assertEquals('Personal Auto', results[0].Appointed_LOBs__c, 'LOB should match filter');
        System.assertEquals(true, results[0].Rater_Available__c, 'Rater Available should match filter');
        System.assertEquals('15%', results[0].Commission_Percent__c, 'Commission percent should match test data');
    }

    @IsTest
    static void testGetCarrierAttributesWithNullFilter() {
        Test.startTest();
        List<Carrier_Attribute__c> results = RI_CarrierAttributeController.getCarrierAttributes(null);
        Test.stopTest();

        System.assertEquals(2, results.size(), 'Should return all carrier attributes when filter is null');
        // Verify commission percentages for both records
        for (Carrier_Attribute__c attr : results) {
            if (attr.State__c == 'GA') {
                System.assertEquals('15%', attr.Commission_Percent__c, 'GA record should have 15% commission');
            } else if (attr.State__c == 'FL') {
                System.assertEquals('12.5%', attr.Commission_Percent__c, 'FL record should have 12.5% commission');
            }
        }
    }

    @IsTest
    static void testGetSimpleQuery() {
        Test.startTest();
        String query = RI_CarrierAttributeController.getSimpleQuery();
        Test.stopTest();

        System.assert(query.contains('SELECT'), 'Query should contain SELECT statement');
        System.assert(query.contains('FROM Carrier_Attribute__c'), 'Query should select from Carrier_Attribute__c');
        System.assert(query.contains('WHERE Carrier__c != \'\''), 'Query should have base filter');
    }

    @IsTest
    static void testGetCarrierAttributesWithMultipleFilters() {
        RI_CarrierAttributeFilter filter = new RI_CarrierAttributeFilter();
        filter.state = 'GA';
        filter.lob = 'Personal Auto';
        filter.raterAvailable = 'true';
        filter.additionalQualifier = 'Test Qualifier';
        filter.appetites = new List<String>{ 'Accepting' };

        Test.startTest();
        List<Carrier_Attribute__c> results = RI_CarrierAttributeController.getCarrierAttributes(filter);
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return one carrier attribute matching all filters');
        System.assertEquals('Accepting', results[0].Rating__c, 'Rating should match filter');
        System.assertEquals('15%', results[0].Commission_Percent__c, 'Commission percent should match test data');
    }

    @IsTest
    static void testFetchCarrierAttributesWithNoAccess() {
        // Create a user with restricted access using utility method
        User restrictedUser = RI_TestUtility.createUser(
            'Test',
            'User',
            [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            false
        );
        insert restrictedUser;

        System.runAs(restrictedUser) {
            Test.startTest();
            try {
                RI_CarrierAttributeController.fetchCarrierAttributes(
                    new RI_CarrierAttributeFilter(),
                    'SELECT Id FROM Carrier_Attribute__c WHERE Source__c = \'Renegade\''
                );
                System.assert(false, 'Expected AuraHandledException was not thrown');
            } catch (AuraHandledException e) {
                System.assert(true, e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testFetchCarrierAttributesWithFilter() {
        RI_CarrierAttributeFilter filter = new RI_CarrierAttributeFilter();
        filter.state = 'GA';
        filter.lob = 'Personal Auto';
        filter.raterAvailable = 'true';

        String baseQuery = 'SELECT Id, State__c, Appointed_LOBs__c, Rater_Available__c, Commission_Percent__c FROM Carrier_Attribute__c WHERE Carrier__c != \'\' AND Source__c = \'Renegade\'';

        Test.startTest();
        List<Carrier_Attribute__c> results = RI_CarrierAttributeController.fetchCarrierAttributes(filter, baseQuery);
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Should return one carrier attribute matching the filter');
        System.assertEquals('GA', results[0].State__c, 'State should match filter');
        System.assertEquals('Personal Auto', results[0].Appointed_LOBs__c, 'LOB should match filter');
        System.assertEquals(true, results[0].Rater_Available__c, 'Rater Available should match filter');
        System.assertEquals('15%', results[0].Commission_Percent__c, 'Commission percent should match test data');
    }
}
