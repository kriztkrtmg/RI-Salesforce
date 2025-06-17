@IsTest
public class RI_QuoteRushController_TEST {
    @TestSetup
    static void setupData() {
        RI_QuoteRush__c settings = new RI_QuoteRush__c(
            Username__c = 'testuser',
            Password__c = 'testpassword',
            Api_Url__c = 'https://test.quoterush.com/api',
            Importer_Url__c = 'https://test.quoterush.com/importer'
        );
        insert settings;

        Account acct = RI_TestUtility.createAccount('Test Account1');
        Account carrierAcct = RI_TestUtility.createCarrierAccount('Travelers');
        carrierAcct.VRNA__NAIC__c = '12345';
        List<Account> accountsToInsert = new List<Account>{ acct, carrierAcct };
        insert accountsToInsert;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__House__c = true;
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        insert policy;
    }

    @IsTest
    static void testCreateLeadId() {
        Account acct = [SELECT Id FROM Account WHERE Name = 'Test Account1' LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new RI_QuoteRushApiMock_TEST.CreateLeadHttpMock());

        Test.startTest();
        Integer leadId = RI_QuoteRushController.getQuoteRushLeadId(acct.Id);
        Test.stopTest();

        System.assertEquals(99999, leadId, 'Expected 99999 as LeadId from QuoteRush.');
    }

    @IsTest
    static void testCreateLeadIdInvalid() {
        Account acct = [SELECT Id FROM Account WHERE Name = 'Test Account1' LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new RI_QuoteRushApiMock_TEST.CreateLeadHttpMockInvalid());

        Test.startTest();
        Integer leadId = RI_QuoteRushController.getQuoteRushLeadId(acct.Id);
        Test.stopTest();

        System.assertEquals(
            null,
            leadId,
            'Expected leadId to be null because the provided value could not be converted to an integer.'
        );
    }

    @IsTest
    static void testCreateLeadIdInvalidStatus() {
        Account acct = [SELECT Id FROM Account WHERE Name = 'Test Account1' LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new RI_QuoteRushApiMock_TEST.CreateLeadHttpMockInvalidStatus());

        Test.startTest();
        Integer leadId = RI_QuoteRushController.getQuoteRushLeadId(acct.Id);
        Test.stopTest();

        System.assertEquals(null, leadId, 'Expected leadId to be null because of non 200 response status.');
    }

    @IsTest
    static void testSyncQuoteRushLeadInfoHome() {
        Account acct = [SELECT Id FROM Account WHERE Name = 'Test Account1' LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Policy_Type__c FROM VRNA__Policy__c LIMIT 1];

        RI_QuoteRushDTO.LeadInfoWrapper wrapper = new RI_QuoteRushDTO.LeadInfoWrapper();
        wrapper.accountId = acct.Id;
        wrapper.policyId = policy.Id;
        wrapper.policyType = policy.VRNA__Policy_Type__c;
        wrapper.leadId = 77777;
        wrapper.state = 'FL';

        Test.setMock(HttpCalloutMock.class, new RI_QuoteRushApiMock_TEST.GetLeadInfoHttpMock());

        Test.startTest();
        Boolean isSuccess = RI_QuoteRushController.syncQuoteRushLeadInfo(wrapper);
        Test.stopTest();

        System.assertEquals(true, isSuccess, 'Expected sync process to be success.');

        // Confirm property record
        Property__c property = [
            SELECT Id, Square_Footage__c, Swimming_Pool_Type__c
            FROM Property__c
            WHERE Account__c = :acct.Id
            ORDER BY LastModifiedDate
            LIMIT 1
        ];
        System.assertNotEquals(null, property, 'Property record should be created.');
        System.assertEquals(2345, property.Square_Footage__c, 'Square footage should be 2345 as set in response mock.');
        System.assertEquals(
            'IN_GROUND_WITH_SLIDE',
            property.Swimming_Pool_Type__c,
            'Expecting IN_GROUND_WITH_SLIDE swimming pool type.'
        );

        // Confirm Schedule for property record
        VRNA__PL_Schedule__c plSchedule = [
            SELECT Id, VRNA__Policy__c, PL_Property_Assets__c
            FROM VRNA__PL_Schedule__c
            WHERE PL_Property_Assets__c = :property.Id
            ORDER BY LastModifiedDate
            LIMIT 1
        ];
        System.assertNotEquals(null, plSchedule, 'Schedule for property should be created.');
        System.assertEquals(
            policy.Id,
            plSchedule.VRNA__Policy__c,
            'Schedule should be created for required policy record.'
        );

        // Confirm coverage record
        VRNA__PL_Coverage_Options__c plCoverage = [
            SELECT Id, VRNA__Dwelling_LimitAmount__c, VRNA__Annual_Hurricane_Deductible__c
            FROM VRNA__PL_Coverage_Options__c
            WHERE VRNA__Policy__c = :policy.Id
            ORDER BY LastModifiedDate
            LIMIT 1
        ];
        System.assertNotEquals(null, plCoverage, 'Coverage record should be created.');
        System.assertEquals(
            200000,
            plCoverage.VRNA__Dwelling_LimitAmount__c,
            'Expecting 200000 as dwelling limit as set in response mock.'
        );
        System.assertEquals(
            2000,
            plCoverage.VRNA__Annual_Hurricane_Deductible__c,
            'Expecting 2000 as hurricane deductible based on 1% value set in response mock.'
        );

        // Confirm Proposed Carrier record
        List<Proposed_Carrier__c> proposedCarriers = [
            SELECT Id, Carrier_Name__c, Policy_Term__c, Premium__c, Policy__c
            FROM Proposed_Carrier__c
            WHERE Policy__c = :policy.Id
        ];
        Account carrierAcct = [SELECT Id FROM Account WHERE Name = 'Travelers' LIMIT 1];
        System.assertEquals(1, proposedCarriers.size(), 'Exactly one Proposed Carrier record should be found');
        System.assertEquals('12 months', proposedCarriers[0].Policy_Term__c, 'Policy Term should be 12 months');
        System.assertEquals(
            carrierAcct.Id,
            proposedCarriers[0].Carrier_Name__c,
            'Expecting Travelers carrier account for created proposed carrier.'
        );
    }
}
