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
         * @description Sets billing company filter for the DTO
         * @param companies List of billing company filters
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withBillingCompanyFilter(
            List<RI_RenewalPipelineExtractorDto.BillingCompanyFilter> companies
        ) {
            params.billingCompanyFilter = companies;
            return this;
        }

        /**
         * @description Sets house filter for the DTO
         * @param isHouse Boolean indicating if house filter is active
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withHouseFilter(Boolean isHouse) {
            params.houseFilter = isHouse;
            return this;
        }

        /**
         * @description Sets expiration date range filter for the DTO
         * @param fromDate Start date
         * @param toDate End date
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withExpirationDateFilter(Date fromDate, Date toDate) {
            params.expirationDateFromFilter = fromDate != null ? String.valueOf(fromDate) : null;
            params.expirationDateToFilter = toDate != null ? String.valueOf(toDate) : null;
            return this;
        }

        /**
         * @description Sets line of business filter for the DTO
         * @param lobs List of selected lines of business
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withLobFilter(List<String> lobs) {
            params.lobFilter = lobs;
            return this;
        }

        /**
         * @description Sets premium range filter for the DTO
         * @param minPremium Minimum premium value
         * @param maxPremium Maximum premium value
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withPremiumRangeFilter(String minPremium, String maxPremium) {
            params.initialPremiumMinimumFilter = minPremium;
            params.initialPremiumMaximumFilter = maxPremium;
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
        policy.VRNA__Initial_Premium_Amount__c = 1000;
        policy.VRNA__Expiration_Date__c = System.today().addDays(10);

        insert policy;

        VRNA__Policy__c renewalPolicy = RI_TestUtility.createPolicy(acct.Id, 'Renewal Prep', false);
        renewalPolicy.VRNA__Prior_Expired_Policy__c = policy.Id;
        renewalPolicy.VRNA__Expiration_Date__c = System.today().addDays(10);
        renewalPolicy.RecordTypeId = POLICY_REMARKET_ID;
        renewalPolicy.VRNA__Initial_Premium_Amount__c = 1000;
        renewalPolicy.VRNA__House__c = true;
        renewalPolicy.VRNA__Department__c = 'Personal';
        renewalPolicy.VRNA__Billing_Company__c = carrierAcct.Id;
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
            .withQuickFilter('Stage', new List<String>{ 'Renewal Prep' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return only Renewal Prep policy');
        System.assertEquals('Renewal Prep', policies[0].VRNA__Status__c, 'Policy should have Renewal Prep status');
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
    static void testQueryRenewalsWithBillingCompanyFilter() {
        // Setup
        Account carrierAcct = [SELECT Id, Name FROM Account WHERE Name = 'Carrier Account' LIMIT 1];
        RI_RenewalPipelineExtractorDto.BillingCompanyFilter companyFilter = new RI_RenewalPipelineExtractorDto.BillingCompanyFilter();
        companyFilter.id = carrierAcct.Id;
        companyFilter.name = carrierAcct.Name;

        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withBillingCompanyFilter(new List<RI_RenewalPipelineExtractorDto.BillingCompanyFilter>{ companyFilter })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return policies for the selected billing company');
        System.assertEquals(
            carrierAcct.Id,
            policies[0].VRNA__Billing_Company__c,
            'Policy should match the selected billing company'
        );
    }

    @isTest
    static void testQueryRenewalsWithHouseFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().withHouseFilter(true).build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return only house policies');
        System.assertEquals(true, policies[0].VRNA__House__c, 'Policy should be a house policy');
    }

    @isTest
    static void testQueryRenewalsWithExpirationDateFilter() {
        // Setup
        Date fromDate = Date.today().addDays(5);
        Date toDate = Date.today().addDays(15);

        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().withExpirationDateFilter(fromDate, toDate).build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return policies within the expiration date range');
    }

    @isTest
    static void testQueryRenewalsWithLobFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withLobFilter(new List<String>{ 'Homeowners' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return policies for the selected line of business');
        System.assertEquals(
            'Homeowners',
            policies[0].VRNA__Policy_Type__c,
            'Policy should match the selected line of business'
        );
    }

    @isTest
    static void testQueryRenewalsWithPremiumRangeFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().withPremiumRangeFilter('500', '1500').build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return policies within the premium range');
        System.assertEquals(
            1000,
            policies[0].VRNA__Initial_Premium_Amount__c,
            'Policy premium should be within the range'
        );
    }

    @isTest
    static void testQueryRenewalsWithMultipleFilters() {
        // Setup
        Account carrierAcct = [SELECT Id, Name FROM Account WHERE Name = 'Carrier Account' LIMIT 1];
        RI_RenewalPipelineExtractorDto.BillingCompanyFilter companyFilter = new RI_RenewalPipelineExtractorDto.BillingCompanyFilter();
        companyFilter.id = carrierAcct.Id;
        companyFilter.name = carrierAcct.Name;

        Date fromDate = Date.today().addDays(5);
        Date toDate = Date.today().addDays(15);

        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withBillingCompanyFilter(new List<RI_RenewalPipelineExtractorDto.BillingCompanyFilter>{ companyFilter })
            .withHouseFilter(true)
            .withExpirationDateFilter(fromDate, toDate)
            .withLobFilter(new List<String>{ 'Homeowners' })
            .withPremiumRangeFilter('500', '1500')
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, policies.size(), 'Should return policies matching all filter criteria');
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
            .withQuickFilter('Stage', new List<String>{ 'Renewal Prep' })
            .withQuickFilter('Tag', new List<String>{ 'Late' })
            .build();

        // Execute
        Test.startTest();
        Integer count = RI_RenewalPipelineQueryService.countRenewals(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, count, 'Should count only matching policies');
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithNoFilters() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(1, counterData.get('totalPolicies'), 'Should count total policies correctly');
        System.assertEquals(0, counterData.get('renewedPolicies'), 'Should count renewed policies correctly');
        System.assertEquals(
            1,
            counterData.get('expiringLobs'),
            'Should count expiring LOBs correctly (same as total policies)'
        );
        System.assertEquals(
            1000.0,
            counterData.get('expiringPremium'),
            'Should calculate expiring premium correctly (sum of total policies)'
        );
        System.assertEquals(0, counterData.get('needsAttention'), 'Should count needs attention correctly');
        System.assertEquals(1, counterData.get('late'), 'Should count late correctly');
        System.assertEquals(0, counterData.get('renewed'), 'Should count renewed correctly');
        System.assertEquals(0, counterData.get('lost'), 'Should count lost correctly');
        System.assertEquals(0.0, counterData.get('savedPercentage'), 'Should calculate saved percentage correctly');
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithQuickFilters() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Stage', new List<String>{ 'Renewal Prep' })
            .build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(1, counterData.get('totalPolicies'), 'Should count total policies with quick filters');
        System.assertEquals(0, counterData.get('renewedPolicies'), 'Should count renewed policies with quick filters');
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithSearchTerm() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().withSearchTerm('Test').build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(1, counterData.get('totalPolicies'), 'Should count total policies with search term');
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithExpirationDateFilter() {
        // Setup
        Date fromDate = Date.today().addDays(5);
        Date toDate = Date.today().addDays(15);
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().withExpirationDateFilter(fromDate, toDate).build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(
            1,
            counterData.get('totalPolicies'),
            'Should count total policies with expiration date filter'
        );
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithBillingCompanyFilter() {
        // Setup
        Account carrierAcct = [SELECT Id, Name FROM Account WHERE Name = 'Carrier Account' LIMIT 1];
        RI_RenewalPipelineExtractorDto.BillingCompanyFilter companyFilter = new RI_RenewalPipelineExtractorDto.BillingCompanyFilter();
        companyFilter.id = carrierAcct.Id;
        companyFilter.name = carrierAcct.Name;

        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withBillingCompanyFilter(new List<RI_RenewalPipelineExtractorDto.BillingCompanyFilter>{ companyFilter })
            .build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(
            1,
            counterData.get('totalPolicies'),
            'Should count total policies with billing company filter'
        );
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithHouseFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().withHouseFilter(true).build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(1, counterData.get('totalPolicies'), 'Should count total policies with house filter');
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithLobFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withLobFilter(new List<String>{ 'Homeowners' })
            .build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(1, counterData.get('totalPolicies'), 'Should count total policies with LOB filter');
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithPremiumRangeFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().withPremiumRangeFilter('500', '1500').build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(
            1,
            counterData.get('totalPolicies'),
            'Should count total policies with premium range filter'
        );
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithMultipleFilters() {
        // Setup
        Account carrierAcct = [SELECT Id, Name FROM Account WHERE Name = 'Carrier Account' LIMIT 1];
        RI_RenewalPipelineExtractorDto.BillingCompanyFilter companyFilter = new RI_RenewalPipelineExtractorDto.BillingCompanyFilter();
        companyFilter.id = carrierAcct.Id;
        companyFilter.name = carrierAcct.Name;

        Date fromDate = Date.today().addDays(5);
        Date toDate = Date.today().addDays(15);

        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withBillingCompanyFilter(new List<RI_RenewalPipelineExtractorDto.BillingCompanyFilter>{ companyFilter })
            .withHouseFilter(true)
            .withExpirationDateFilter(fromDate, toDate)
            .withLobFilter(new List<String>{ 'Homeowners' })
            .withPremiumRangeFilter('500', '1500')
            .withQuickFilter('Stage', new List<String>{ 'Renewal Prep' })
            .build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(1, counterData.get('totalPolicies'), 'Should count total policies with multiple filters');
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithRenewedPolicy() {
        // Setup - Create a renewed policy
        Account acct = [SELECT Id FROM Account WHERE Name = 'Test Account1' LIMIT 1];
        Account carrierAcct = [SELECT Id FROM Account WHERE Name = 'Carrier Account' LIMIT 1];

        VRNA__Policy__c renewedPolicy = RI_TestUtility.createPolicy(acct.Id, 'Renewal', false);
        renewedPolicy.VRNA__Prior_Expired_Policy__c = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Status__c = 'New'
            LIMIT 1
        ]
        .Id;
        renewedPolicy.VRNA__Expiration_Date__c = System.today().addDays(10);
        renewedPolicy.RecordTypeId = POLICY_REMARKET_ID;
        renewedPolicy.VRNA__Initial_Premium_Amount__c = 1000;
        renewedPolicy.VRNA__House__c = true;
        renewedPolicy.VRNA__Department__c = 'Personal';
        renewedPolicy.VRNA__Billing_Company__c = carrierAcct.Id;
        insert renewedPolicy;

        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(2, counterData.get('totalPolicies'), 'Should count total policies including renewed');
        System.assertEquals(1, counterData.get('renewedPolicies'), 'Should count renewed policies correctly');
        System.assertEquals(
            2,
            counterData.get('expiringLobs'),
            'Should count expiring LOBs correctly (same as total policies)'
        );
        System.assertEquals(
            2000.0,
            counterData.get('expiringPremium'),
            'Should calculate expiring premium correctly (sum of total policies)'
        );
        System.assertEquals(1, counterData.get('renewed'), 'Should count static renewed correctly');
    }

    @isTest
    static void testGetRenewalPipelineCounterDataWithStageCounts() {
        // Setup - Create policies with different stages
        Account acct = [SELECT Id FROM Account WHERE Name = 'Test Account1' LIMIT 1];
        Account carrierAcct = [SELECT Id FROM Account WHERE Name = 'Carrier Account' LIMIT 1];

        // Create a policy that would have 'Needs Attention' stage
        VRNA__Policy__c needsAttentionPolicy = RI_TestUtility.createPolicy(acct.Id, 'Pre-Renewal', false);
        needsAttentionPolicy.VRNA__Prior_Expired_Policy__c = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Status__c = 'New'
            LIMIT 1
        ]
        .Id;
        needsAttentionPolicy.VRNA__Expiration_Date__c = System.today().addDays(5);
        needsAttentionPolicy.RecordTypeId = POLICY_REMARKET_ID;
        needsAttentionPolicy.VRNA__Initial_Premium_Amount__c = 1000;
        needsAttentionPolicy.VRNA__House__c = true;
        needsAttentionPolicy.VRNA__Department__c = 'Personal';
        needsAttentionPolicy.VRNA__Billing_Company__c = carrierAcct.Id;
        insert needsAttentionPolicy;

        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().build();

        // Execute
        Test.startTest();
        Map<String, Object> counterData = RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(2, counterData.get('totalPolicies'), 'Should count total policies including stage-based');
        System.assertEquals(
            2,
            counterData.get('expiringLobs'),
            'Should count expiring LOBs correctly (same as total policies)'
        );
        System.assertEquals(
            2000.0,
            counterData.get('expiringPremium'),
            'Should calculate expiring premium correctly (sum of total policies)'
        );
        // Note: Stage counts depend on Renewal_Stage__c formula field, so we test the structure
        System.assertNotEquals(null, counterData.get('needsAttention'), 'Should have needs attention count');
        System.assertNotEquals(null, counterData.get('late'), 'Should have late count');
    }
}
