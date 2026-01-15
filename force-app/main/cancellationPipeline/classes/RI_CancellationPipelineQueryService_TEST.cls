/**
 * @description       : Test class for RI_CancellationPipelineQueryService
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 09-17-2025
 * @last modified by  : Ranjan Koirala
 **/
@isTest
@SuppressWarnings('PMD.CyclomaticComplexity')
private class RI_CancellationPipelineQueryService_TEST {
    private static Id getProfileId(String name) {
        Profile profile = [SELECT Id, Name FROM Profile WHERE Name = :name LIMIT 1];
        return profile.Id;
    }

    /**
     * @description Builder class for constructing RI_CancellationPipelineExtractorDto test parameters
     */
    private class ParamsBuilder {
        private RI_CancellationPipelineExtractorDto params;

        /**
         * @description Constructor initializes a new RI_CancellationPipelineExtractorDto with default limit and offset
         */
        public ParamsBuilder() {
            params = new RI_CancellationPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;
            params.quickFilters = new Map<String, List<String>>();
        }

        /**
         * @description Sets a quick filter for the DTO
         * @param category The filter category (e.g., 'Tag', 'Status', 'LOB')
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
         * @description Sets LOB filter for the DTO
         * @param lobs List of selected lines of business
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withLobFilter(String[] lobs) {
            params.lobFilter = lobs;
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
         * @description Sets cancellation date range filter for the DTO
         * @param fromDate Start date
         * @param toDate End date
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withCancellationDateFilter(Date fromDate, Date toDate) {
            params.cancellationDateFromFilter = fromDate != null ? String.valueOf(fromDate) : null;
            params.cancellationDateToFilter = toDate != null ? String.valueOf(toDate) : null;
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
         * @description Sets billing company filter for the DTO
         * @param companies List of billing company filters
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withBillingCompanyFilter(
            List<RI_CancellationPipelineExtractorDto.BillingCompanyFilter> companies
        ) {
            params.billingCompanyFilter = companies;
            return this;
        }

        /**
         * @description Sets primary producer filter for the DTO
         * @param producers List of primary producer filters
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withPrimaryProducerFilter(
            List<RI_CancellationPipelineExtractorDto.PrimaryProducerFilter> producers
        ) {
            params.primaryProducerFilter = producers;
            return this;
        }

        /**
         * @description Sets account manager filter for the DTO
         * @param managers List of account manager filters
         * @return ParamsBuilder for chaining
         */
        public ParamsBuilder withAccountManagerFilter(
            List<RI_CancellationPipelineExtractorDto.AccountManagerFilter> managers
        ) {
            params.accountManagerFilter = managers;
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
         * @description Returns the built RI_CancellationPipelineExtractorDto instance
         * @return RI_CancellationPipelineExtractorDto
         */
        public RI_CancellationPipelineExtractorDto build() {
            return params;
        }
    }

    @testSetup
    static void setupTestData() {
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        // Create Ledger record with the same name as the Agency used on policies
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
        insert ledger;

        AcctSeed__Accounting_Variable__c av1 = RI_TestUtility.createAccountingVariable(
            'Renegade Insurance LLC',
            'GL Account Variable 1'
        );
        AcctSeed__Accounting_Variable__c av2 = RI_TestUtility.createAccountingVariable(
            'Platform',
            'GL Account Variable 2'
        );
        List<AcctSeed__Accounting_Variable__c> accountingVariablesToInsert = new List<AcctSeed__Accounting_Variable__c>{
            av1,
            av2
        };
        insert accountingVariablesToInsert;

        // Create test Account
        Account testAccount = RI_TestUtility.createAccount('TestAccount One');
        testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
        testAccount.Branch__c = 'Platform';
        testAccount.Customer_Tier__c = 'Gold';
        insert testAccount;

        Id writtenPL = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;

        // Create test Policies with different scenarios to trigger cancellation tags
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            // Policy 1: "Not Started" tag - Cancellation Task Status = "Not Started"
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            // Policy 2: "In Progress" tag - Cancellation Task Status = "In Progress"
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            // Policy 3: "Lost" tag - Policy status = "Not Written (Not Sold)"
            RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false)
        };

        // Update policy fields to trigger specific cancellation tags
        // Policy 1: "Not Started" tag - Cancellation Task Status = "Not Started"
        policies[0].VRNA__Policy_Type__c = 'Homeowners';
        policies[0].RecordTypeId = writtenPL;
        policies[0].VRNA__Status__c = 'Pending Cancellation';
        policies[0].VRNA__Cancellation_Date__c = Date.today();
        policies[0].VRNA__Initial_Premium_Amount__c = 1000;
        policies[0].VRNA__Expiration_Date__c = Date.today().addDays(30);
        policies[0].VRNA__Effective_Date__c = Date.today().addDays(-180);
        policies[0].VRNA__Department__c = 'Personal';
        policies[0].Cancellation_Task_Status__c = 'Not Started'; // This triggers "Not Started" tag
        policies[0].Ever_Cancelled__c = true; // Ensure it doesn't trigger "Saved" logic
        policies[0].Latest_PCH_Type__c = null; // Ensure it doesn't trigger "Saved" logic
        policies[0].VRNA__Superseded_By__c = null; // Ensure no superseding policy
        policies[0].CCV_Policy__c = false;
        policies[0].VRNA__Package_Type__c = 'Monoline';

        // Policy 2: "In Progress" tag - Cancellation Task Status = "In Progress"
        policies[1].VRNA__Policy_Type__c = 'Homeowners';
        policies[1].RecordTypeId = writtenPL;
        policies[1].VRNA__Status__c = 'Pending Cancellation';
        policies[1].VRNA__Cancellation_Date__c = Date.today().addDays(15);
        policies[1].VRNA__Initial_Premium_Amount__c = 2000;
        policies[1].VRNA__Expiration_Date__c = Date.today().addDays(60);
        policies[1].VRNA__Effective_Date__c = Date.today().addDays(-120);
        policies[1].VRNA__Department__c = 'Personal';
        policies[1].Cancellation_Task_Status__c = 'In Progress'; // This triggers "In Progress" tag
        policies[1].Ever_Cancelled__c = true; // Ensure it doesn't trigger "Saved" logic
        policies[1].Latest_PCH_Type__c = null; // Ensure it doesn't trigger "Saved" logic
        policies[1].VRNA__Superseded_By__c = null; // Ensure no superseding policy
        policies[1].CCV_Policy__c = false;
        policies[1].VRNA__Package_Type__c = 'Monoline';

        // Policy 3: "Lost" tag - Cancellation date more than 15 days ago (will get "Lost" tag)
        policies[2].VRNA__Policy_Type__c = 'Homeowners';
        policies[2].RecordTypeId = writtenPL;
        policies[2].VRNA__Status__c = 'Pending Cancellation'; // Use valid status
        policies[2].VRNA__Cancellation_Date__c = Date.today().addDays(-16); // More than 15 days ago = "Lost" tag
        policies[2].VRNA__Initial_Premium_Amount__c = 3000;
        policies[2].VRNA__Expiration_Date__c = Date.today().addDays(90);
        policies[2].VRNA__Effective_Date__c = Date.today().addDays(-90);
        policies[2].VRNA__Department__c = 'Personal';
        policies[2].Ever_Cancelled__c = true;
        policies[2].Latest_PCH_Type__c = null;
        policies[2].VRNA__Superseded_By__c = null; // Ensure no superseding policy
        policies[2].CCV_Policy__c = false;
        policies[2].VRNA__Package_Type__c = 'Monoline';
        policies[2].Cancellation_Task_Status__c = null; // Not "In Progress" so it will be "Lost" (not "In Progress")

        // Set billing types for testing billing type filters
        policies[0].VRNA__Billing_Type__c = 'Direct';
        policies[1].VRNA__Billing_Type__c = 'Agency';
        policies[2].VRNA__Billing_Type__c = 'Broker';

        // Set cancellation reasons for testing type filters
        policies[0].Latest_Cancellation_Reason__c = 'Non-Payment';
        policies[1].Latest_Cancellation_Reason__c = 'Underwriting Reasons';
        policies[2].Latest_Cancellation_Reason__c = 'AOR';

        // Set billing companies, producers, and account managers for testing filters
        Account carrierAcct = RI_TestUtility.createCarrierAccount('Test Carrier Account');
        insert carrierAcct;

        Id producerProfileId = getProfileId('RNG Producer');
        User producerUser = RI_TestUtility.createUser('Test', 'Producer', producerProfileId);
        producerUser.Username = 'producer@renegadeinsurance.com';
        producerUser.Email = 'producer@renegadeinsurance.com';
        producerUser.Id = null;
        insert producerUser;

        Id amProfileId = getProfileId('RNG Account Manager');
        User amUser = RI_TestUtility.createUser('Test', 'AccountManager', amProfileId);
        amUser.Username = 'am@renegadeinsurance.com';
        amUser.Email = 'am@renegadeinsurance.com';
        amUser.Id = null;
        amUser.VRNA__Account_Manager__c = true;
        insert amUser;

        // Assign billing companies, producers, and account managers to policies
        policies[0].VRNA__Billing_Company__c = carrierAcct.Id;
        policies[0].VRNA__Primary_Producer__c = producerUser.Id;
        policies[0].VRNA__Account_Manager__c = amUser.Id;

        policies[1].VRNA__Billing_Company__c = carrierAcct.Id;
        policies[1].VRNA__Primary_Producer__c = producerUser.Id;
        policies[1].VRNA__Account_Manager__c = amUser.Id;

        policies[2].VRNA__Billing_Company__c = carrierAcct.Id;
        policies[2].VRNA__Primary_Producer__c = producerUser.Id;
        policies[2].VRNA__Account_Manager__c = amUser.Id;

        insert policies;
    }

    @isTest
    static void testQueryPoliciesWithNoFilters() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder().build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertEquals(3, policies.size(), 'Should return all test policies when no filters applied');
    }

    @isTest
    static void testQueryPoliciesWithCancellationDateQuickFilter() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Cancellation Date', new List<String>{ 'Last 30 Days' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify - Should return policies with cancellation dates in the last 30 days
        System.assert(!policies.isEmpty(), 'Should return policies with cancellation dates in last 30 days');
        for (VRNA__Policy__c policy : policies) {
            System.assertNotEquals(null, policy.VRNA__Cancellation_Date__c, 'Policy should have a cancellation date');
            // Verify the date is within the last 30 days (inclusive of today)
            System.assert(
                policy.VRNA__Cancellation_Date__c >= Date.today().addDays(-30) &&
                    policy.VRNA__Cancellation_Date__c <= Date.today(),
                'Cancellation date should be within last 30 days'
            );
        }
    }

    @isTest
    static void testQueryPoliciesWithMultipleCancellationDateQuickFilters() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Cancellation Date', new List<String>{ 'Last 30 Days', 'Last 7 Days' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify - Should return policies matching either date range
        System.assert(!policies.isEmpty(), 'Should return policies matching cancellation date filters');
        for (VRNA__Policy__c policy : policies) {
            System.assertNotEquals(null, policy.VRNA__Cancellation_Date__c, 'Policy should have a cancellation date');
            // Verify the date is within the specified ranges
            Boolean isInLast30Days =
                policy.VRNA__Cancellation_Date__c >= Date.today().addDays(-30) &&
                policy.VRNA__Cancellation_Date__c <= Date.today();
            Boolean isInLast7Days =
                policy.VRNA__Cancellation_Date__c >= Date.today().addDays(-7) &&
                policy.VRNA__Cancellation_Date__c <= Date.today();

            System.assert(isInLast30Days || isInLast7Days, 'Cancellation date should be within specified ranges');
        }
    }

    @isTest
    static void testQueryPoliciesWithLobFilter() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withLobFilter(new List<String>{ 'Homeowners' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertEquals(3, policies.size(), 'Should return all Personal LOB policies');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals('Homeowners', policy.VRNA__Policy_Type__c, 'Policy should be Personal LOB');
        }
    }

    @isTest
    static void testQueryPoliciesWithSearchTerm() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder().withSearchTerm('TestAccount').build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(!policies.isEmpty(), 'Should return policies matching search term');
    }

    @isTest
    static void testQueryPoliciesWithCancellationDateFilter() {
        // Setup
        Date fromDate = Date.today().addDays(-30);
        Date toDate = Date.today().addDays(30);

        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withCancellationDateFilter(fromDate, toDate)
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(!policies.isEmpty(), 'Should return policies within cancellation date range');
    }

    @isTest
    static void testQueryPoliciesWithExpirationDateFilter() {
        // Setup
        Date fromDate = Date.today();
        Date toDate = Date.today().addDays(100);

        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withExpirationDateFilter(fromDate, toDate)
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(!policies.isEmpty(), 'Should return policies within expiration date range');
    }

    @isTest
    static void testCountPoliciesWithNoFilters() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder().build();

        // Execute
        Test.startTest();
        Integer count = RI_CancellationPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Verify
        System.assertEquals(3, count, 'Should count all test policies when no filters applied');
    }

    @isTest
    static void testCountPoliciesWithQuickFilters() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Tag', new List<String>{ 'In Progress' })
            .withQuickFilter('Status', new List<String>{ 'Pending Cancellation' })
            .build();

        // Execute
        Test.startTest();
        Integer count = RI_CancellationPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Verify
        System.assertEquals(1, count, 'Should count exactly one In Progress policy');
    }

    @isTest
    static void testCountPoliciesWithCancellationDateQuickFilters() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Cancellation Date', new List<String>{ 'Last 30 Days' })
            .build();

        // Execute
        Test.startTest();
        Integer count = RI_CancellationPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(count > 0, 'Should count policies with cancellation dates in last 30 days');
    }

    @isTest
    static void testQueryPoliciesWithBillingTypeQuickFilter() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Billing Type', new List<String>{ 'Direct' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(!policies.isEmpty(), 'Should return policies with Direct billing type');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals('Direct', policy.VRNA__Billing_Type__c, 'Policy should have Direct billing type');
        }
    }

    @isTest
    static void testQueryPoliciesWithMultipleBillingTypeQuickFilters() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Billing Type', new List<String>{ 'Direct', 'Agency Billed' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(!policies.isEmpty(), 'Should return policies with specified billing types');
        for (VRNA__Policy__c policy : policies) {
            // Check that billing type matches one of the expected values (after mapping)
            Boolean isValidBillingType =
                policy.VRNA__Billing_Type__c == 'Direct' ||
                policy.VRNA__Billing_Type__c == 'Agency';
            System.assert(isValidBillingType, 'Policy should have valid billing type: ' + policy.VRNA__Billing_Type__c);
        }
    }

    @isTest
    static void testQueryPoliciesWithTypeQuickFilter() {
        // Setup - Test with 'Non-Payment' type which maps to 'Non-Payment' cancellation reason
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Type', new List<String>{ 'Non-Payment' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(!policies.isEmpty(), 'Should return policies with Non-Payment type');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals(
                'Non-Payment',
                policy.Latest_Cancellation_Reason__c,
                'Policy should have Non-Payment cancellation reason'
            );
        }
    }

    @isTest
    static void testQueryPoliciesWithMultipleTypeQuickFilters() {
        // Setup - Test with multiple types that map to different cancellation reasons
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Type', new List<String>{ 'Non-Payment', 'Underwriting' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(!policies.isEmpty(), 'Should return policies with specified types');
        for (VRNA__Policy__c policy : policies) {
            // Check that cancellation reason matches one of the expected values
            Boolean isValidReason =
                policy.Latest_Cancellation_Reason__c == 'Non-Payment' ||
                policy.Latest_Cancellation_Reason__c == 'Underwriting Reasons';
            System.assert(
                isValidReason,
                'Policy should have valid cancellation reason: ' + policy.Latest_Cancellation_Reason__c
            );
        }
    }

    @isTest
    static void testQueryPoliciesWithAORBORTypeQuickFilter() {
        // Setup - Test with 'AOR / BOR' type which maps to both 'AOR' and 'Broker of Record Change'
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Type', new List<String>{ 'AOR / BOR' })
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(!policies.isEmpty(), 'Should return policies with AOR / BOR type');
        for (VRNA__Policy__c policy : policies) {
            // Check that cancellation reason matches one of the AOR/BOR values
            Boolean isValidReason =
                policy.Latest_Cancellation_Reason__c == 'AOR' ||
                policy.Latest_Cancellation_Reason__c == 'Broker of Record Change';
            System.assert(
                isValidReason,
                'Policy should have AOR or Broker of Record Change reason: ' + policy.Latest_Cancellation_Reason__c
            );
        }
    }

    @isTest
    static void testCountPoliciesWithBillingTypeQuickFilters() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Billing Type', new List<String>{ 'Direct' })
            .build();

        // Execute
        Test.startTest();
        Integer count = RI_CancellationPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(count > 0, 'Should count policies with Direct billing type');
    }

    @isTest
    static void testCountPoliciesWithTypeQuickFilters() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withQuickFilter('Type', new List<String>{ 'Non-Payment' })
            .build();

        // Execute
        Test.startTest();
        Integer count = RI_CancellationPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(count > 0, 'Should count policies with Non-Payment type');
    }

    @isTest
    static void testQueryPoliciesWithBillingCompanyFilter() {
        // Setup
        Account carrierAcct = [SELECT Id, Name FROM Account WHERE Name = 'Test Carrier Account' LIMIT 1];
        RI_CancellationPipelineExtractorDto.BillingCompanyFilter companyFilter = new RI_CancellationPipelineExtractorDto.BillingCompanyFilter();
        companyFilter.id = carrierAcct.Id;
        companyFilter.name = carrierAcct.Name;

        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withBillingCompanyFilter(
                new List<RI_CancellationPipelineExtractorDto.BillingCompanyFilter>{ companyFilter }
            )
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertEquals(3, policies.size(), 'Should return policies for the selected billing company');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals(
                carrierAcct.Id,
                policy.VRNA__Billing_Company__c,
                'Policy should match the selected billing company'
            );
        }
    }

    @isTest
    static void testQueryPoliciesWithPrimaryProducerFilter() {
        // Setup
        User producerUser = [SELECT Id, Name FROM User WHERE Email = 'producer@renegadeinsurance.com' LIMIT 1];
        RI_CancellationPipelineExtractorDto.PrimaryProducerFilter producerFilter = new RI_CancellationPipelineExtractorDto.PrimaryProducerFilter();
        producerFilter.id = producerUser.Id;
        producerFilter.name = producerUser.Name;

        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withPrimaryProducerFilter(
                new List<RI_CancellationPipelineExtractorDto.PrimaryProducerFilter>{ producerFilter }
            )
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertEquals(3, policies.size(), 'Should return policies for the selected primary producer');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals(
                producerUser.Id,
                policy.VRNA__Primary_Producer__c,
                'Policy should match the selected primary producer'
            );
        }
    }
    @isTest
    static void testQueryPoliciesWithAccountManagerFilter() {
        // Setup
        User amUser = [SELECT Id, Name FROM User WHERE Email = 'am@renegadeinsurance.com' LIMIT 1];
        RI_CancellationPipelineExtractorDto.AccountManagerFilter managerFilter = new RI_CancellationPipelineExtractorDto.AccountManagerFilter();
        managerFilter.id = amUser.Id;
        managerFilter.name = amUser.Name;

        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withAccountManagerFilter(
                new List<RI_CancellationPipelineExtractorDto.AccountManagerFilter>{ managerFilter }
            )
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertEquals(3, policies.size(), 'Should return policies for the selected account manager');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals(
                amUser.Id,
                policy.VRNA__Account_Manager__c,
                'Policy should match the selected account manager'
            );
        }
    }
    /**
     * @description Test getCancellationPipelineCounterData with no filters
     */
    @isTest
    static void testGetCancellationPipelineCounterDataNoFilters() {
        // Given
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder().build();

        // When
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineQueryService.getCancellationPipelineCounterData(
            params
        );
        Test.stopTest();

        // Then
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(
            counterData.containsKey('pendingCancellationPremiumTotal'),
            'Should contain pendingCancellationPremiumTotal'
        );
        System.assert(counterData.containsKey('flatCancelledPolicyCount'), 'Should contain flatCancelledPolicyCount');
        System.assert(counterData.containsKey('flatCancelledPremiumTotal'), 'Should contain flatCancelledPremiumTotal');
        System.assert(counterData.containsKey('cancelledPolicyCount'), 'Should contain cancelledPolicyCount');
        System.assert(counterData.containsKey('cancelledPremiumTotal'), 'Should contain cancelledPremiumTotal');
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }

    /**
     * @description Test getCancellationPipelineCounterData with null parameters
     */
    @isTest
    static void testGetCancellationPipelineCounterDataNullParams() {
        // When
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineQueryService.getCancellationPipelineCounterData(null);
        Test.stopTest();

        // Then
        System.assertNotEquals(null, counterData, 'Counter data should not be null even with null params');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assertEquals(
            0,
            counterData.get('pendingCancellationPolicyCount'),
            'Should have 0 pending cancellation policies with null params'
        );
    }

    /**
     * @description Test getCancellationPipelineCounterData error handling
     */
    @isTest
    static void testGetCancellationPipelineCounterDataErrorHandling() {
        // Given - Create invalid params that would cause an error
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.searchTerm = 'INVALID_QUERY_SYNTAX_CAUSING_ERROR';

        // When
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineQueryService.getCancellationPipelineCounterData(
            params
        );
        Test.stopTest();

        // Then - Should return default values
        System.assertNotEquals(null, counterData, 'Counter data should not be null even on error');
        System.assertEquals(
            0,
            counterData.get('pendingCancellationPolicyCount'),
            'Should have 0 pending cancellation policies on error'
        );
        System.assertEquals(
            0,
            counterData.get('flatCancelledPolicyCount'),
            'Should have 0 flat cancelled policies on error'
        );
        System.assertEquals(0, counterData.get('cancelledPolicyCount'), 'Should have 0 cancelled policies on error');
        System.assertEquals(
            0,
            counterData.get('pendingCancellationPremiumTotal'),
            'Should have 0 pending cancellation premium on error'
        );
        System.assertEquals(
            0,
            counterData.get('flatCancelledPremiumTotal'),
            'Should have 0 flat cancelled premium on error'
        );
        System.assertEquals(0, counterData.get('cancelledPremiumTotal'), 'Should have 0 cancelled premium on error');
        System.assertEquals(0, counterData.get('totalPremium'), 'Should have 0 total premium on error');
    }

    /**
     * @description Test individual count methods
     */
    @isTest
    static void testIndividualCountMethods() {
        // Given
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder().build();

        // When
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineQueryService.getCancellationPipelineCounterData(
            params
        );
        Test.stopTest();

        // Then - Verify the calculation logic
        Integer pendingCount = (Integer) counterData.get('pendingCancellationPolicyCount');
        Integer flatCancelledCount = (Integer) counterData.get('flatCancelledPolicyCount');
        Integer cancelledCount = (Integer) counterData.get('cancelledPolicyCount');

        // Verify we have some data
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('flatCancelledPolicyCount'), 'Should contain flatCancelledPolicyCount');
        System.assert(counterData.containsKey('cancelledPolicyCount'), 'Should contain cancelledPolicyCount');

        // Verify counts are non-negative
        System.assert(pendingCount >= 0, 'Pending cancellation count should be non-negative');
        System.assert(flatCancelledCount >= 0, 'Flat cancelled count should be non-negative');
        System.assert(cancelledCount >= 0, 'Cancelled count should be non-negative');

        // Verify total calculation
        Integer total = pendingCount + flatCancelledCount + cancelledCount;
        System.assert(total >= 0, 'Total should be non-negative');

        // Verify premium totals are present
        System.assert(
            counterData.containsKey('pendingCancellationPremiumTotal'),
            'Should contain pendingCancellationPremiumTotal'
        );
        System.assert(counterData.containsKey('flatCancelledPremiumTotal'), 'Should contain flatCancelledPremiumTotal');
        System.assert(counterData.containsKey('cancelledPremiumTotal'), 'Should contain cancelledPremiumTotal');
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }

    /**
     * @description Test queryPolicies with house filter
     */
    @isTest
    static void testQueryPoliciesWithHouseFilter() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.houseFilter = true;

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, policies, 'Should return policies list');
    }

    /**
     * @description Test queryPolicies with department filter
     */
    @isTest
    static void testQueryPoliciesWithDepartmentFilter() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        RI_CancellationPipelineExtractorDto.DepartmentFilter deptFilter = new RI_CancellationPipelineExtractorDto.DepartmentFilter();
        deptFilter.value = 'Personal';
        deptFilter.label = 'Personal';
        params.departmentFilter = new List<RI_CancellationPipelineExtractorDto.DepartmentFilter>{ deptFilter };

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, policies, 'Should return policies list');
    }

    /**
     * @description Test queryPolicies with branch filter
     */
    @isTest
    static void testQueryPoliciesWithBranchFilter() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        RI_CancellationPipelineExtractorDto.BranchFilter branchFilter = new RI_CancellationPipelineExtractorDto.BranchFilter();
        branchFilter.value = 'Platform';
        branchFilter.label = 'Platform';
        params.branchFilter = new List<RI_CancellationPipelineExtractorDto.BranchFilter>{ branchFilter };

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, policies, 'Should return policies list');
    }

    /**
     * @description Test queryPolicies with invalid date formats
     */
    @isTest
    static void testQueryPoliciesWithInvalidDates() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.cancellationDateFromFilter = 'invalid-date';
        params.cancellationDateToFilter = 'invalid-date';
        params.expirationDateFromFilter = 'invalid-date';
        params.expirationDateToFilter = 'invalid-date';

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertNotEquals(null, policies, 'Should return policies list even with invalid dates');
    }

    /**
     * @description Test queryPolicies with null and empty collections
     */
    @isTest
    static void testQueryPoliciesWithNullAndEmptyCollections() {
        // Setup - Test with null collections
        RI_CancellationPipelineExtractorDto paramsNull = new RI_CancellationPipelineExtractorDto();
        paramsNull.lobFilter = null;
        paramsNull.branchFilter = null;
        paramsNull.departmentFilter = null;
        paramsNull.csrFilter = null;
        paramsNull.billingCompanyFilter = null;
        paramsNull.primaryProducerFilter = null;
        paramsNull.accountManagerFilter = null;

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policiesNull = RI_CancellationPipelineQueryService.queryPolicies(paramsNull);
        Test.stopTest();

        // Verify null collections
        System.assertNotEquals(null, policiesNull, 'Should return policies list even with null collections');

        // Setup - Test with empty collections
        RI_CancellationPipelineExtractorDto paramsEmpty = new RI_CancellationPipelineExtractorDto();
        paramsEmpty.lobFilter = new List<String>();
        paramsEmpty.branchFilter = new List<RI_CancellationPipelineExtractorDto.BranchFilter>();
        paramsEmpty.departmentFilter = new List<RI_CancellationPipelineExtractorDto.DepartmentFilter>();
        paramsEmpty.csrFilter = new List<RI_CancellationPipelineExtractorDto.CSRFilter>();
        paramsEmpty.billingCompanyFilter = new List<RI_CancellationPipelineExtractorDto.BillingCompanyFilter>();
        paramsEmpty.primaryProducerFilter = new List<RI_CancellationPipelineExtractorDto.PrimaryProducerFilter>();
        paramsEmpty.accountManagerFilter = new List<RI_CancellationPipelineExtractorDto.AccountManagerFilter>();

        // Execute
        List<VRNA__Policy__c> policiesEmpty = RI_CancellationPipelineQueryService.queryPolicies(paramsEmpty);

        // Verify empty collections
        System.assertNotEquals(null, policiesEmpty, 'Should return policies list even with empty collections');
    }
}
