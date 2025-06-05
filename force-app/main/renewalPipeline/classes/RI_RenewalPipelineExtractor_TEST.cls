/**
 * @description       : Class to test the RI_RenewalPipelineExtractor
 * @author            : Sumee
 * @group             :
 * @last modified on  : 06-02-2025
 **/
@isTest
public class RI_RenewalPipelineExtractor_TEST {
    static final Id POLICY_PERSONAL_WRITTEN_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Written_PL')
        .getRecordTypeId();

    /**
     * @description       : Builder class to build the params for the Renewal Pipeline Extractor
     **/
    private class ParamsBuilder {
        private RI_RenewalPipelineExtractorDto params;

        public ParamsBuilder() {
            params = new RI_RenewalPipelineExtractorDto();
            params.limitSize = 2;
            params.offsetSize = 0;
        }

        /*
         * @description       : Method to set the tag filter
         **/
        public ParamsBuilder withTagFilter(String[] tags) {
            params.tagFilter = tags;
            return this;
        }

        /*
         * @description       : Method to set the lob filter
         **/
        public ParamsBuilder withLobFilter(String[] lob) {
            params.lobFilter = lob;
            return this;
        }

        /*
         * @description       : Method to build the params
         **/
        public RI_RenewalPipelineExtractorDto build() {
            return params;
        }
    }

    /**
     * @description       : Method to setup the test data
     **/
    @testSetup
    static void setupTestData() {
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }
        // Create Ledger setup to match the Agency name
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        // Create Ledger record with the same name as the Agency used on policies
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
        insert ledger;

        List<User> users = new List<User>();

        User accountManagerUser = new User();
        accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;

        // Create users
        User producerUser = new User();
        producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'producerUser@renegadeinsurance.com';
        producerUser.Email = 'producerUser@renegadeinsurance.com';
        producerUser.Id = null;

        users.addAll(new List<User>{ producerUser, accountManagerUser });

        insert users;

        List<Account> accounts = new List<Account>();
        // Create Carrier Account
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        accounts.add(carrierAccount);

        // Create test Account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('TestAccount One');
        testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
        testAccount.Branch__c = 'Platform';
        accounts.add(testAccount);

        insert accounts;

        // Get Record Types
        Id writtenPL = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;

        // Create Policy with status Pre-Qualification but DON'T insert yet
        VRNA__Policy__c preQualPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        preQualPolicy.VRNA__Primary_Producer__c = producerUser.Id;
        preQualPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        preQualPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
        preQualPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        preQualPolicy.VRNA__Branch__c = 'Platform';

        insert preQualPolicy;

        // Create a Proposed Carrier with Status = 'Won'
        Proposed_Carrier__c carrier = RI_TestUtility.createProposedCarrier(testAccount.Id, preQualPolicy.Id);
        carrier.Carrier_Name__c = carrierAccount.Id;
        carrier.Status__c = 'Won';

        // Insert Policy now, and update the Proposed Carrier to link to this Policy
        carrier.Policy__c = preQualPolicy.Id;
        insert carrier;

        // Assign RecordTypeId before inserting — assume writtenPL is already defined
        preQualPolicy.RecordTypeId = writtenPL;
        preQualPolicy.VRNA__Policy_Type__c = 'Homeowners';
        preQualPolicy.VRNA__Expiration_Date__c = System.today().addDays(10);
        preQualPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        preQualPolicy.VRNA__Department__c = 'Personal';
        preQualPolicy.Date_Bound__c = System.today().addDays(15);
        preQualPolicy.VRNA__Effective_Date__c = System.today();
        preQualPolicy.Approval_Status__c = 'Approved';
        preQualPolicy.VRNA__Branch__c = 'Main';
        preQualPolicy.VRNA__Account_Manager__c = accountManagerUser.Id; // use current user
        preQualPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        preQualPolicy.VRNA__Agency_Code__c = 'XYZ123';
        preQualPolicy.VRNA__Policy_Number__c = 'P00001';
        preQualPolicy.VRNA__Billing_Company__c = carrierAccount.Id;
        preQualPolicy.VRNA__Billing_Type__c = 'Agency Bill';
        preQualPolicy.Payment_Type__c = 'ACH / EFT';
        preQualPolicy.VRNA__Address_1__c = '123 Main St';
        preQualPolicy.VRNA__City__c = 'Atlanta';
        preQualPolicy.VRNA__Postal_Code__c = '30301';
        preQualPolicy.VRNA__State_txt__c = 'GA';
        preQualPolicy.VRNA__Initial_Premium_Amount__c = 1000;
        preQualPolicy.RecordTypeId = POLICY_PERSONAL_WRITTEN_ID;
        preQualPolicy.VRNA__Status__c = 'New';

        update preQualPolicy;
    }

    /**
     * @description       : Method to test the getRenewalPipelineData method with valid params
     **/
    @isTest
    static void testGetRenewalPipelineDataValid() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineExtractor.getRenewalPipelineData(
            new ParamsBuilder().withTagFilter(new List<String>{ 'Expiring Soon' }).build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(1, policies.size(), 'Should return both Expiring Soon policies');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals('Expiring Soon', policy.Renewal_Tag__c, 'Policy should have Expiring Soon tag');
        }
    }

    /**
     * @description       : Method to test the getRenewalPipelineData method with invalid params
     **/
    @isTest
    static void testGetRenewalPipelineDataInvalid() {
        // Setup - Create invalid params to force exception
        RI_RenewalPipelineExtractorDto invalidParams = new RI_RenewalPipelineExtractorDto();
        invalidParams.addedDateFromFilter = 'invalid-date';

        // Act & Assert
        Test.startTest();
        try {
            RI_RenewalPipelineExtractor.getRenewalPipelineData(invalidParams);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            // Just check that an exception was thrown, without checking the specific message
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }

    /**
     * @description       : Method to test the getRenewalPipelineCount method with valid params
     **/
    @isTest
    static void testGetRenewalPipelineCountValid() {
        // Act
        Test.startTest();
        Integer count = RI_RenewalPipelineExtractor.getRenewalPipelineCount(
            new ParamsBuilder().withTagFilter(new List<String>{ 'Expiring Soon' }).build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(1, count, 'Should count both Expiring Soon policies');
    }

    /**
     * @description       : Method to test the getRenewalPipelineCount method with invalid params
     **/
    @isTest
    static void testGetRenewalPipelineCountInvalid() {
        // Setup - Create invalid params to force exception
        RI_RenewalPipelineExtractorDto invalidParams = new ParamsBuilder().build();
        invalidParams.addedDateFromFilter = 'invalid-date';

        // Act & Assert
        Test.startTest();
        try {
            RI_RenewalPipelineExtractor.getRenewalPipelineCount(invalidParams);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            // Just check that an exception was thrown, without checking the specific message
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }

    /**
     * @description       : Method to test the filterPoliciesByMultipleCriteria method
     **/
    @isTest
    static void testFilterPoliciesByMultipleCriteria() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineExtractor.getRenewalPipelineData(
            new ParamsBuilder()
                .withTagFilter(new List<String>{ 'Expiring Soon' })
                .withLobFilter(new List<String>{ 'Personal' })
                .build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(1, policies.size(), 'Should return only the Personal Expiring Soon policy');
        System.assertEquals('Expiring Soon', policies[0].Renewal_Tag__c, 'Policy should have Expiring Soon tag');
        System.assertEquals('Personal', policies[0].VRNA__Department__c, 'Policy should be in Personal department');
    }
}
