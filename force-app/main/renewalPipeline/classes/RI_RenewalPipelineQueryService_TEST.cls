/**
 * @description       : Test class for RI_RenewalPipelineQueryService
 * @author            : Kishan
 * @group             : Renewal Pipeline
 * @last modified on  : 06-11-2025
 **/
@isTest
private class RI_RenewalPipelineQueryService_TEST {
    public static final Id POLICY_REMARKET_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Remarket_PL')
        .getRecordTypeId();

    private static Id getProfileId(String name) {
        Profile profile = [SELECT Id, Name FROM Profile WHERE Name = :name LIMIT 1];
        return profile.Id;
    }

    /**
     * @description Builder class for constructing RI_RenewalPipelineExtractorDto test parameters
     */
    private class ParamsBuilder {
        private RI_RenewalPipelineExtractorDto params;

        /**
         * @description Constructor initializes a new RI_RenewalPipelineExtractorDto with default limit and offset
         */
        public ParamsBuilder() {
            params = new RI_RenewalPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;
            params.quickFilters = new Map<String, List<String>>();
        }

        /**
         * @description Sets a quick filter for the DTO
         * @param category The filter category (e.g., 'Stage', 'Tag')
         * @param values List of filter values
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withQuickFilter(String category, List<String> values) {
            if (values != null && !values.isEmpty()) {
                params.quickFilters.put(category, values);
            }
            return this;
        }

        /**
         * @description Sets the search term for the DTO
         * @param term The search term
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withSearchTerm(String term) {
            params.searchTerm = term;
            return this;
        }

        /**
         * @description Returns the built RI_RenewalPipelineExtractorDto instance
         * @return RI_RenewalPipelineExtractorDto
         */
        public RI_RenewalPipelineExtractorDto build() {
            return params;
        }
    }

    @testSetup
    static void setupTestData() {
        Id amProfileId = getProfileId('RNG Account Manager');

        User amUser = RI_TestUtility.createUser('New', 'AccountManager', amProfileId);
        amUser.Username = 'amUser@renegadeinsurance.com';
        amUser.Email = 'amUser@renegadeinsurance.com';
        amUser.Id = null;
        amUser.VRNA__Account_Manager__c = true;
        insert amUser;

        Account acct = RI_TestUtility.createAccount('Test Account1');
        Account carrierAcct = RI_TestUtility.createCarrierAccount('Carrier Account');
        List<Account> accounts = new List<Account>{ acct, carrierAcct };
        insert accounts;

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC';
        insert ledger;

        VRNA__Policy__c policy = RI_TestUtility.createWrittenPolicy(acct.Id, false);
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        policy.VRNA__Account_Manager__c = amUser.Id;
        policy.VRNA__Billing_Frequency__c = 'Annual';
        policy.VRNA__Billing_Company__c = carrierAcct.Id;
        policy.VRNA__Issuing_Carrier__c = carrierAcct.Id;
        policy.VRNA__Address_1__c = 'Test Address';
        policy.VRNA__Package_Type__c = 'Monoline';
        policy.Initial_Amount_Collected__c = 100;
        policy.VRNA__Billing_Type__c = 'Direct';
        policy.VRNA__Department__c = 'Personal';
        policy.VRNA__Agency_Code__c = '123123';
        policy.VRNA__Postal_Code__c = '12345';
        policy.Approval_Status__c = 'Draft';
        policy.Date_Bound__c = Date.today();
        policy.VRNA__City__c = 'Test City';
        policy.VRNA__State_txt__c = 'GA';
        policy.Payment_Type__c = 'Cash';
        policy.VRNA__Status__c = 'New';
        policy.Pay_Mode__c = 'Manual';
        policy.VRNA__House__c = true;
        policy.CCV_Policy__c = false;
        policy.VRNA__Policy_Number__c = '123456789';

        insert policy;

        VRNA__Policy__c renewalPolicy = RI_TestUtility.createPolicy(acct.Id, 'Pre-Renewal', false);
        renewalPolicy.VRNA__Prior_Expired_Policy__c = policy.Id;
        renewalPolicy.VRNA__Expiration_Date__c = System.today().addDays(10);
        renewalPolicy.RecordTypeId = POLICY_REMARKET_ID;
        insert renewalPolicy;
    }

    @isTest
    static void testQueryRenewalsWithNoFilters() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return all test policies when no filters applied');
    }

    @isTest
    static void testQueryRenewalsWithStageFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Stage', new List<String>{ 'Pre-Renewal' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return only Pre-Renewal policy');
        System.assertEquals('Pre-Renewal', policies[0].VRNA__Status__c, 'Policy should have Pre-Renewal status');
    }

    @isTest
    static void testQueryRenewalsWithTagFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Tag', new List<String>{ 'Late' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return only High Risk policy');
        System.assertEquals('Late', policies[0].Renewal_Stage__c, 'Policy should have High Risk tag');
    }

    @isTest
    static void testQueryRenewalsWithMultipleFilters() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Stage', new List<String>{ 'Pre-Renewal' })
            .withQuickFilter('Tag', new List<String>{ 'Late' })
            .withSearchTerm('Test Account')
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return exactly one matching policy');
    }

    @isTest
    static void testCountRenewalsWithNoFilters() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().build();

        // Execute
        Test.startTest();
        Integer count = RI_RenewalPipelineQueryService.countRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, count, 'Should count all test policies when no filters applied');
    }

    @isTest
    static void testCountRenewalsWithFilters() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Stage', new List<String>{ 'Pre-Renewal' })
            .withQuickFilter('Tag', new List<String>{ 'Late' })
            .build();

        // Execute
        Test.startTest();
        Integer count = RI_RenewalPipelineQueryService.countRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, count, 'Should count only matching policies');
    }
}
