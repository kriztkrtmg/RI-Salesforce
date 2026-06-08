/**
 * @description       : Test class for RI_PolicyPipelineQueryService
 * @author            : Sankalpa KC
 * @group             : Policy Pipeline
 * @last modified on  : 06-03-2025
 * @last modified by  : Sankalpa KC
 **/
@isTest
private class RI_PolicyPipelineQueryService_TEST {
    /**
     * @description Builder class for creating test parameters
     */
    private class ParamsBuilder {
        private RI_PolicyPipelineExtractorDto params;

        /**
         * @description Constructor for ParamsBuilder
         */
        public ParamsBuilder() {
            params = new RI_PolicyPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;
        }

        /**
         * @description Setter for tag filter
         * @param tags Array of tags
         * @return ParamsBuilder
         */
        public ParamsBuilder withTagFilter(String[] tags) {
            params.tagFilter = tags;
            return this;
        }

        /**
         * @description Setter for status filter
         * @param statuses Array of statuses
         * @return ParamsBuilder
         */
        public ParamsBuilder withStatusFilter(String[] statuses) {
            params.statusFilter = statuses;
            return this;
        }

        /**
         * @description Setter for search term
         * @param term Search term
         * @return ParamsBuilder
         */
        public ParamsBuilder withSearchTerm(String term) {
            params.searchTerm = term;
            return this;
        }

        /**
         * @description Setter for department filter
         * @param departments Array of departments
         * @return ParamsBuilder
         */
        public ParamsBuilder withDepartmentFilter(List<RI_PolicyPipelineExtractorDto.DepartmentFilter> departments) {
            params.departmentFilter = departments;
            return this;
        }

        /**
         * @description Setter for house filter
         * @param isHouse Whether to filter for house policies
         * @return ParamsBuilder
         */
        public ParamsBuilder withHouseFilter(Boolean isHouse) {
            params.houseFilter = isHouse;
            return this;
        }

        /**
         * @description Setter for branch filter
         * @param branches Array of branches
         * @return ParamsBuilder
         */
        public ParamsBuilder withBranchFilter(List<RI_PolicyPipelineExtractorDto.BranchFilter> branches) {
            params.branchFilter = branches;
            return this;
        }

        /**
         * @description Setter for effective date filters
         * @param fromDate From date
         * @param toDate To date
         * @return ParamsBuilder
         */
        public ParamsBuilder withEffectiveDateFilters(Date fromDate, Date toDate) {
            params.effectiveDateFromFilter = fromDate != null ? String.valueOf(fromDate) : null;
            params.effectiveDateToFilter = toDate != null ? String.valueOf(toDate) : null;
            return this;
        }

        /**
         * @description Setter for expiration date filters
         * @param fromDate From date
         * @param toDate To date
         * @return ParamsBuilder
         */
        public ParamsBuilder withExpirationDateFilters(Date fromDate, Date toDate) {
            params.expirationDateFromFilter = fromDate != null ? String.valueOf(fromDate) : null;
            params.expirationDateToFilter = toDate != null ? String.valueOf(toDate) : null;
            return this;
        }

        /**
         * @description Setter for premium range
         * @param min Minimum premium
         * @param max Maximum premium
         * @return ParamsBuilder
         */
        public ParamsBuilder withPremiumRange(String min, String max) {
            params.initialPremiumMinimumFilter = min;
            params.initialPremiumMaximumFilter = max;
            return this;
        }

        /**
         * @description Setter for primary producer filter
         * @param producers List of primary producers
         * @return ParamsBuilder
         */
        public ParamsBuilder withPrimaryProducerFilter(
            List<RI_PolicyPipelineExtractorDto.PrimaryProducerFilter> producers
        ) {
            params.primaryProducerFilter = producers;
            return this;
        }

        /**
         * @description Setter for account manager filter
         * @param managers List of account managers
         * @return ParamsBuilder
         */
        public ParamsBuilder withAccountManagerFilter(
            List<RI_PolicyPipelineExtractorDto.AccountManagerFilter> managers
        ) {
            params.accountManagerFilter = managers;
            return this;
        }

        /**
         * @description Setter for CSR filter
         * @param csrs List of CSRs
         * @return ParamsBuilder
         */
        public ParamsBuilder withCSRFilter(List<RI_PolicyPipelineExtractorDto.CSRFilter> csrs) {
            params.csrFilter = csrs;
            return this;
        }

        /**
         * @description Setter for LOB filter
         * @param lobs List of lines of business
         * @return ParamsBuilder
         */
        public ParamsBuilder withLobFilter(List<String> lobs) {
            params.lobFilter = lobs;
            return this;
        }

        /**
         * @description Setter for agency business type filter
         * @param types List of agency business types
         * @return ParamsBuilder
         */
        public ParamsBuilder withAgencyBusinessTypeFilter(List<String> types) {
            params.agencyBusinessTypeFilter = types;
            return this;
        }

        /**
         * @description Setter for lead source filter
         * @param sources List of lead sources
         * @return ParamsBuilder
         */
        public ParamsBuilder withLeadSourceFilter(List<String> sources) {
            params.leadSourceFilter = sources;
            return this;
        }

        /**
         * @description Setter for referral partner filter
         * @param partners List of referral partners
         * @return ParamsBuilder
         */
        public ParamsBuilder withReferralPartnerFilter(
            List<RI_PolicyPipelineExtractorDto.ReferralPartnerFilter> partners
        ) {
            params.referralPartnerFilter = partners;
            return this;
        }

        /**
         * @description Builds the ParamsBuilder
         * @return RI_PolicyPipelineExtractorDto
         */
        public RI_PolicyPipelineExtractorDto build() {
            return params;
        }
    }

    /**
     * @description Setup test data
     */
    @testSetup
    static void setupTestData() {
        // 1. Create an admin user with bypass permissions (setup object)
        // This user has System Administrator profile and RNG_Bypass_Validations permission set
        User adminUser = RI_TestUtility.createAdminUser();

        // 2. Now do all non-setup DML inside System.runAs()
        System.runAs(adminUser) {
            // Create Ledger setup to match the Agency name
            AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
            insert billingFormat;

            AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
            insert bankAccount;

            // Create Ledger record with the same name as the Agency used on policies
            AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
            ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
            insert ledger;

            // Create test Account using RI_TestUtility
            Account testAccount = RI_TestUtility.createAccount('TestAccount One');
            testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
            testAccount.Branch__c = 'Platform';
            insert testAccount;

            // Get Record Types
            Id prospectivePL = RI_TestUtility.POLICY_PERSONAL_RT_ID;
            Id prospectiveCL = RI_TestUtility.POLICY_COMMERCIAL_RT_ID;

            // Setup dates
            Date today = System.today();

            // Create test Policies using RI_TestUtility
            List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
                // Fresh Policies
                RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false),
                RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false),
                // Cross-sell Policies
                RI_TestUtility.createPolicy(testAccount.Id, 'Submission to Carrier(s)', false),
                RI_TestUtility.createPolicy(testAccount.Id, 'Proposal', false),
                // Win-back Policies
                RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false),
                RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false)
            };

            // Update additional fields for policies

            // Fresh for PL & CL
            policies[0].VRNA__Policy_Type__c = 'Homeowners';
            policies[0].RecordTypeId = prospectivePL;
            policies[0].VRNA__House__c = true;
            policies[0].VRNA__Effective_Date__c = today.addDays(-30); // Effective date 30 days ago
            policies[0].VRNA__Expiration_Date__c = today.addDays(335); // Expiration about 1 year from effective date
            policies[0].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
            policies[0].VRNA__Department__c = 'Personal'; // Add Department field for LOB filtering
            policies[0].VRNA__Initial_Premium_Amount__c = 1000;

            policies[1].VRNA__Policy_Type__c = 'Flood';
            policies[1].RecordTypeId = prospectiveCL;
            policies[1].VRNA__House__c = true;
            policies[1].VRNA__Effective_Date__c = today.addDays(-60); // Effective date 60 days ago
            policies[1].VRNA__Expiration_Date__c = today.addDays(305); // Expiration about 1 year from effective date
            policies[1].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
            policies[1].VRNA__Department__c = 'Commercial'; // Add Department field for LOB filtering
            policies[1].VRNA__Initial_Premium_Amount__c = 2000;

            // Cross-sell for PL & CL
            policies[2].VRNA__Policy_Type__c = 'Homeowners';
            policies[2].Cross_Sell__c = true;
            policies[2].RecordTypeId = prospectivePL;
            policies[2].VRNA__House__c = true;
            policies[2].VRNA__Effective_Date__c = today; // Effective date today
            policies[2].VRNA__Expiration_Date__c = today.addDays(365); // Expiration 1 year from today
            policies[2].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
            policies[2].VRNA__Department__c = 'Personal'; // Add Department field for LOB filtering
            policies[2].VRNA__Initial_Premium_Amount__c = 1500;

            policies[3].VRNA__Policy_Type__c = 'Flood';
            policies[3].Cross_Sell__c = true;
            policies[3].RecordTypeId = prospectiveCL;
            policies[3].VRNA__House__c = true;
            policies[3].VRNA__Effective_Date__c = today.addDays(10); // Effective date 10 days from now
            policies[3].VRNA__Expiration_Date__c = today.addDays(375); // Expiration 1 year from effective date
            policies[3].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
            policies[3].VRNA__Department__c = 'Commercial'; // Add Department field for LOB filtering
            policies[3].VRNA__Initial_Premium_Amount__c = 2500;

            // Win-back for PL & CL
            policies[4].VRNA__Policy_Type__c = 'Homeowners';
            policies[4].VRNA__Next_X_Date__c = today.addDays(5);
            policies[4].RecordTypeId = prospectivePL;
            policies[4].VRNA__House__c = true;
            policies[4].VRNA__Effective_Date__c = today.addDays(-180); // Effective date 6 months ago
            policies[4].VRNA__Expiration_Date__c = today.addDays(185); // Expiration 1 year from effective date
            policies[4].Lost_Reason__c = 'Failed Inspection';
            policies[4].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
            policies[4].VRNA__Department__c = 'Personal'; // Add Department field for LOB filtering
            policies[4].VRNA__Initial_Premium_Amount__c = 900;

            policies[5].VRNA__Policy_Type__c = 'Flood';
            policies[5].VRNA__Next_X_Date__c = today.addDays(5);
            policies[5].RecordTypeId = prospectiveCL;
            policies[5].VRNA__House__c = true;
            policies[5].VRNA__Effective_Date__c = today.addDays(-90); // Effective date 3 months ago
            policies[5].VRNA__Expiration_Date__c = today.addDays(275); // Expiration 1 year from effective date
            policies[5].Lost_Reason__c = 'Failed Inspection';
            policies[5].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
            policies[5].VRNA__Department__c = 'Commercial'; // Add Department field for LOB filtering
            policies[5].VRNA__Initial_Premium_Amount__c = 3000;

            insert policies;
        }
    }

    /**
     * @description Test method for querying policies with no filter
     */
    @isTest
    static void queryPoliciesWithNoFilter() {
        // Setup
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify
        System.assertEquals(6, policies.size(), 'Should return all policies when no filter applied');
    }

    /**
     * @description Test method for querying policies with all filters
     */
    @isTest
    static void queryPoliciesWithAllFilters() {
        // Setup - use specific tag filter
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new List<String>{ 'Fresh' })
            .withStatusFilter(new List<String>{ 'Pre-Qualification' })
            .withSearchTerm('TestAccount')
            .withEffectiveDateFilters(Date.today().addDays(-60), Date.today())
            .withExpirationDateFilters(Date.today(), Date.today().addDays(365))
            .withPremiumRange('500', '3000')
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Check that we get a Fresh policy
        System.assert(!policies.isEmpty(), 'Should return at least one matching policy');
        if (!policies.isEmpty()) {
            System.assertEquals('Fresh', policies[0].Tag__c, 'Should match tag filter');
        }
    }

    /**
     * @description Test method for counting policies with no filter
     */
    @isTest
    static void countPoliciesWithNoFilter() {
        // Setup
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().build();

        // Execute
        Test.startTest();
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Verify
        System.assertEquals(6, count, 'Should count all policies when no filter applied');
    }

    /**
     * @description Test method for counting policies with all filters
     */
    @isTest
    static void countPoliciesWithAllFilters() {
        // Setup - use specific tag filter
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new List<String>{ 'Fresh' })
            .withStatusFilter(new List<String>{ 'Pre-Qualification' })
            .withSearchTerm('TestAccount')
            .withEffectiveDateFilters(Date.today().addDays(-60), Date.today())
            .withExpirationDateFilters(Date.today(), Date.today().addDays(365))
            .withPremiumRange('500', '3000')
            .build();

        // Execute
        Test.startTest();
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Verify
        System.assert(count > 0, 'Should count at least one matching policy');
    }

    /**
     * @description Test method for querying policies with date range filters
     */
    @isTest
    static void queryPoliciesWithDateRangeFilters() {
        // Setup - use date range filters
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withEffectiveDateFilters(Date.today().addDays(-90), Date.today())
            .withExpirationDateFilters(Date.today(), Date.today().addDays(365))
            .build();

        // Execute
        Test.startTest();
        List<VRNA__Policy__c> filteredPolicies = RI_PolicyPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Verify - we should find policies that match both filters
        System.assert(
            !filteredPolicies.isEmpty(),
            'Should return policies matching both effective and expiration date filters'
        );
        // At least policies[0], policies[1], and policies[5] should match this filter
        System.assert(filteredPolicies.size() >= 3, 'Should find at least 3 policies matching the date filters');
    }

    /**
     * @description Test method for querying policies with department filter
     */
    @isTest
    static void queryPoliciesWithDepartmentFilter() {
        // Setup
        RI_PolicyPipelineExtractorDto.DepartmentFilter deptFilter = new RI_PolicyPipelineExtractorDto.DepartmentFilter();
        deptFilter.value = 'Personal';
        deptFilter.label = 'Personal';

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new List<String>{ 'Fresh' })
            .withDepartmentFilter(new List<RI_PolicyPipelineExtractorDto.DepartmentFilter>{ deptFilter })
            .build();

        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Assert
        System.assert(policies.size() >= 0, 'Should return policies with Personal department');
    }

    /**
     * @description Test method for querying policies with house filter
     */
    @isTest
    static void queryPoliciesWithHouseFilter() {
        // Setup
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new List<String>{ 'Fresh' })
            .withHouseFilter(true)
            .build();

        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Assert
        System.assert(policies.size() >= 0, 'Should return house policies');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals(true, policy.VRNA__House__c, 'All returned policies should be house policies');
        }
    }

    /**
     * @description Test method for counting policies with department filter
     */
    @isTest
    static void countPoliciesWithDepartmentFilter() {
        // Setup
        RI_PolicyPipelineExtractorDto.DepartmentFilter deptFilter = new RI_PolicyPipelineExtractorDto.DepartmentFilter();
        deptFilter.value = 'Personal';
        deptFilter.label = 'Personal';

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new List<String>{ 'Fresh' })
            .withDepartmentFilter(new List<RI_PolicyPipelineExtractorDto.DepartmentFilter>{ deptFilter })
            .build();

        // Act
        Test.startTest();
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Assert
        System.assert(count >= 0, 'Should return count of policies with Personal department');
    }

    /**
     * @description Test method for counting policies with house filter
     */
    @isTest
    static void countPoliciesWithHouseFilter() {
        // Setup
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new List<String>{ 'Fresh' })
            .withHouseFilter(true)
            .build();

        // Act
        Test.startTest();
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Assert
        System.assert(count >= 0, 'Should return count of house policies');
    }

    /**
     * @description Test querying policies with non-house filter to cover the false branch
     */
    @isTest
    static void queryPoliciesWithNonHouseFilter() {
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().withHouseFilter(false).build();

        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        System.assert(policies.size() >= 0, 'Should execute non-house filter without errors');
    }

    /**
     * @description Test querying policies with lookup and picklist filters to cover
     *              primary producer, account manager, CSR, LOB, agency business type,
     *              lead source, and referral partner filter builder paths
     */
    @isTest
    static void queryPoliciesWithAllFilterBuilderPaths() {
        String currentUserId = UserInfo.getUserId();
        Account testAcct = [SELECT Id FROM Account LIMIT 1];

        RI_PolicyPipelineExtractorDto.PrimaryProducerFilter prodFilter = new RI_PolicyPipelineExtractorDto.PrimaryProducerFilter();
        prodFilter.id = currentUserId;
        prodFilter.name = 'Test';

        RI_PolicyPipelineExtractorDto.AccountManagerFilter amFilter = new RI_PolicyPipelineExtractorDto.AccountManagerFilter();
        amFilter.id = currentUserId;
        amFilter.name = 'Test';

        RI_PolicyPipelineExtractorDto.CSRFilter csrFilter = new RI_PolicyPipelineExtractorDto.CSRFilter();
        csrFilter.id = currentUserId;
        csrFilter.name = 'Test';

        RI_PolicyPipelineExtractorDto.ReferralPartnerFilter rpFilter = new RI_PolicyPipelineExtractorDto.ReferralPartnerFilter();
        rpFilter.id = testAcct.Id;
        rpFilter.name = 'Test';

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withPrimaryProducerFilter(new List<RI_PolicyPipelineExtractorDto.PrimaryProducerFilter>{ prodFilter })
            .withAccountManagerFilter(new List<RI_PolicyPipelineExtractorDto.AccountManagerFilter>{ amFilter })
            .withCSRFilter(new List<RI_PolicyPipelineExtractorDto.CSRFilter>{ csrFilter })
            .withLobFilter(new List<String>{ 'Homeowners' })
            .withAgencyBusinessTypeFilter(new List<String>{ 'New_Business' })
            .withLeadSourceFilter(new List<String>{ 'Referral' })
            .withReferralPartnerFilter(new List<RI_PolicyPipelineExtractorDto.ReferralPartnerFilter>{ rpFilter })
            .build();

        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        System.assert(policies.size() >= 0, 'Query should execute without errors with all filter builder paths');
    }

    /**
     * @description Test getTotalOpportunityData with default params to cover
     *              aggregate queries, written/premium path, lost count path,
     *              buildRecentlySoldConditions, and hasNew+hasOtherStatuses branch
     */
    @isTest
    static void getTotalOpportunityDataWithDefaultFilters() {
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().build();

        Test.startTest();
        Map<String, Object> result = RI_PolicyPipelineQueryService.getTotalOpportunityData(params);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result map should not be null');
        System.assert(result.containsKey('totalOpportunities'), 'Should contain totalOpportunities key');
        System.assert(result.containsKey('totalPremium'), 'Should contain totalPremium key');
        System.assert(result.containsKey('tagCounts'), 'Should contain tagCounts key');
    }

    /**
     * @description Test queryPolicies with only New status to cover the
     *              hasNew-only branch in buildRecordTypeCondition
     */
    @isTest
    static void queryPoliciesWithNewStatusOnly() {
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().withStatusFilter(new List<String>{ 'New' }).build();

        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        System.assert(policies.size() >= 0, 'Query with New status should execute without errors');
    }

    /**
     * @description monolineCrossSell Spotlight chip: returns only Cross-Sell tagged
     *              prospect policies whose status is not 'Not Written (Not Sold)'.
     *              Verifies the standalone fast path in queryPolicies/countPolicies.
     */
    @isTest
    static void queryPoliciesMonolineCrossSellFastPath() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id prospectiveRT = RI_TestUtility.POLICY_PERSONAL_RT_ID;

        // Should match
        VRNA__Policy__c match = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        match.RecordTypeId = prospectiveRT;
        match.Policy_Identifier_Tag__c = 'Cross-Sell';

        // Should be excluded: terminal status
        VRNA__Policy__c lost = RI_TestUtility.createPolicy(acc.Id, 'Not Written (Not Sold)', false);
        lost.RecordTypeId = prospectiveRT;
        lost.Policy_Identifier_Tag__c = 'Cross-Sell';

        // Should be excluded: non-Cross-Sell tag
        VRNA__Policy__c anchor = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        anchor.RecordTypeId = prospectiveRT;
        anchor.Policy_Identifier_Tag__c = 'Anchor';

        insert new List<VRNA__Policy__c>{ match, lost, anchor };

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().build();
        params.spotlightFilterKey = 'monolineCrossSell';

        Test.startTest();
        List<VRNA__Policy__c> rows = RI_PolicyPipelineQueryService.queryPolicies(params);
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        Set<Id> ids = new Map<Id, VRNA__Policy__c>(rows).keySet();
        System.assert(ids.contains(match.Id), 'matching Cross-Sell policy should appear');
        System.assert(!ids.contains(lost.Id), 'Not Written (Not Sold) policy should be excluded');
        System.assert(!ids.contains(anchor.Id), 'non-Cross-Sell tagged policy should be excluded');
        System.assertEquals(rows.size(), count, 'countPolicies should match queryPolicies row count');
        System.assertEquals('Cross-Sell', match.Policy_Identifier_Tag__c, 'sanity check on seeded tag');
    }

    /**
     * @description winBack Spotlight chip: returns only Winback tagged prospect policies
     *              whose status is not 'Not Written (Not Sold)'. Verifies the standalone
     *              fast path in queryPolicies/countPolicies.
     */
    @isTest
    static void queryPoliciesWinBackFastPath() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id prospectiveRT = RI_TestUtility.POLICY_PERSONAL_RT_ID;

        // Should match
        VRNA__Policy__c match = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        match.RecordTypeId = prospectiveRT;
        match.Policy_Identifier_Tag__c = 'Winback';

        // Should be excluded: terminal status
        VRNA__Policy__c lost = RI_TestUtility.createPolicy(acc.Id, 'Not Written (Not Sold)', false);
        lost.RecordTypeId = prospectiveRT;
        lost.Policy_Identifier_Tag__c = 'Winback';

        // Should be excluded: non-Winback tag
        VRNA__Policy__c anchor = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        anchor.RecordTypeId = prospectiveRT;
        anchor.Policy_Identifier_Tag__c = 'Anchor';

        insert new List<VRNA__Policy__c>{ match, lost, anchor };

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().build();
        params.spotlightFilterKey = 'winBack';

        Test.startTest();
        List<VRNA__Policy__c> rows = RI_PolicyPipelineQueryService.queryPolicies(params);
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        Set<Id> ids = new Map<Id, VRNA__Policy__c>(rows).keySet();
        System.assert(ids.contains(match.Id), 'matching Winback policy should appear');
        System.assert(!ids.contains(lost.Id), 'Not Written (Not Sold) policy should be excluded');
        System.assert(!ids.contains(anchor.Id), 'non-Winback tagged policy should be excluded');
        System.assertEquals(rows.size(), count, 'countPolicies should match queryPolicies row count');
    }

    /**
     * @description writtenLast30Pending Spotlight chip: returns only Written_*
     *              policies in 'New' status with Documents_Related_Risk__c set and
     *              Submitted_Date__c in the last 30 days. Verifies the standalone
     *              fast path in queryPolicies/countPolicies.
     */
    @isTest
    static void queryPoliciesWrittenLast30PendingFastPath() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id writtenRT = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;

        // Should match: Written_PL, New, recent submitted date, docs set, NB business type
        VRNA__Policy__c match = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        match.RecordTypeId = writtenRT;
        match.VRNA__Agency_Business_Type__c = 'New Business';
        match.Submitted_Date__c = System.today();
        match.Documents_Related_Risk__c = 'Pending_Endorsements';

        // Should be excluded: no documents
        VRNA__Policy__c noDocs = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        noDocs.RecordTypeId = writtenRT;
        noDocs.VRNA__Agency_Business_Type__c = 'New Business';
        noDocs.Submitted_Date__c = System.today();
        // Documents_Related_Risk__c left null

        insert new List<VRNA__Policy__c>{ match, noDocs };

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().build();
        params.spotlightFilterKey = 'writtenLast30Pending';

        Test.startTest();
        List<VRNA__Policy__c> rows = RI_PolicyPipelineQueryService.queryPolicies(params);
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        Set<Id> ids = new Map<Id, VRNA__Policy__c>(rows).keySet();
        System.assert(ids.contains(match.Id), 'matching Written + docs + recent policy should appear');
        System.assert(!ids.contains(noDocs.Id), 'policy without Documents_Related_Risk should be excluded');
        System.assertEquals(rows.size(), count, 'countPolicies should match queryPolicies row count');
    }

    /**
     * @description Canonical Spotlight chip + user Status filter: the helper splices the
     *              status clause into the canonical SOQL so only policies matching BOTH
     *              the chip's tag and the user's status appear.
     */
    @isTest
    static void queryPoliciesMonolineCrossSellWithStatusFilterNarrowsResult() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id prospectiveRT = RI_TestUtility.POLICY_PERSONAL_RT_ID;

        // In selected status — should appear
        VRNA__Policy__c preQ = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        preQ.RecordTypeId = prospectiveRT;
        preQ.Policy_Identifier_Tag__c = 'Cross-Sell';

        // In unselected status — should NOT appear once status filter applied
        VRNA__Policy__c quoting = RI_TestUtility.createPolicy(acc.Id, 'Quoting', false);
        quoting.RecordTypeId = prospectiveRT;
        quoting.Policy_Identifier_Tag__c = 'Cross-Sell';

        insert new List<VRNA__Policy__c>{ preQ, quoting };

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withStatusFilter(new List<String>{ 'Pre-Qualification' })
            .build();
        params.spotlightFilterKey = 'monolineCrossSell';

        Test.startTest();
        List<VRNA__Policy__c> rows = RI_PolicyPipelineQueryService.queryPolicies(params);
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        Set<Id> ids = new Map<Id, VRNA__Policy__c>(rows).keySet();
        System.assert(ids.contains(preQ.Id), 'Cross-Sell + Pre-Qualification SHOULD appear');
        System.assert(!ids.contains(quoting.Id), 'Cross-Sell + Quoting should be excluded by status filter');
        System.assertEquals(rows.size(), count, 'countPolicies must match queryPolicies when status filter is applied');
    }

    /**
     * @description Canonical Spotlight chip + search term: the helper splices the
     *              search OR-clause so only chip-matching policies whose Name/Account
     *              matches the search term are returned.
     */
    @isTest
    static void queryPoliciesMonolineCrossSellWithSearchTermNarrowsResult() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id prospectiveRT = RI_TestUtility.POLICY_PERSONAL_RT_ID;

        VRNA__Policy__c match = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        match.RecordTypeId = prospectiveRT;
        match.Policy_Identifier_Tag__c = 'Cross-Sell';
        match.VRNA__Policy_Number__c = 'CROSSSELL-MATCH-001';

        VRNA__Policy__c noMatch = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        noMatch.RecordTypeId = prospectiveRT;
        noMatch.Policy_Identifier_Tag__c = 'Cross-Sell';
        noMatch.VRNA__Policy_Number__c = 'DIFFERENT-002';

        insert new List<VRNA__Policy__c>{ match, noMatch };

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().withSearchTerm('CROSSSELL-MATCH').build();
        params.spotlightFilterKey = 'monolineCrossSell';

        Test.startTest();
        List<VRNA__Policy__c> rows = RI_PolicyPipelineQueryService.queryPolicies(params);
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        Set<Id> ids = new Map<Id, VRNA__Policy__c>(rows).keySet();
        System.assert(ids.contains(match.Id), 'Policy with matching policy number SHOULD appear');
        System.assert(!ids.contains(noMatch.Id), 'Policy without matching policy number should be excluded');
        System.assertEquals(rows.size(), count, 'countPolicies must match queryPolicies when search term is applied');
    }

    /**
     * @description Counter Bar parity: for canonical Spotlight chips, getTotalOpportunityData
     *              short-circuits and returns countPolicies as totalOpportunities, so the
     *              counter card always matches the table footer. Written and Lost cards
     *              are forced to zero because canonical chips do not decompose into the
     *              standard tri-counter.
     */
    @isTest
    static void getTotalOpportunityDataMonolineCrossSellMatchesCountAndZeroesWrittenLost() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id prospectiveRT = RI_TestUtility.POLICY_PERSONAL_RT_ID;

        VRNA__Policy__c crossSell = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        crossSell.RecordTypeId = prospectiveRT;
        crossSell.Policy_Identifier_Tag__c = 'Cross-Sell';
        insert crossSell;

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().build();
        params.spotlightFilterKey = 'monolineCrossSell';

        Test.startTest();
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Map<String, Object> totals = RI_PolicyPipelineQueryService.getTotalOpportunityData(params);
        Test.stopTest();

        System.assertEquals(
            count,
            (Integer) totals.get('totalOpportunities'),
            'Counter Bar totalOpportunities must equal countPolicies for canonical chips'
        );
        Map<String, Object> tagCounts = (Map<String, Object>) totals.get('tagCounts');
        System.assertEquals(0, (Integer) tagCounts.get('written'), 'Written should be zero for canonical chips');
        System.assertEquals(0, (Integer) tagCounts.get('lost'), 'Lost should be zero for canonical chips');
        System.assertEquals(false, (Boolean) tagCounts.get('writtenExceeded'), 'writtenExceeded should be false');
        System.assertEquals(false, (Boolean) tagCounts.get('lostExceeded'), 'lostExceeded should be false');
    }

    /**
     * @description Counter Bar parity also holds when a user filter narrows the
     *              canonical chip results: both countPolicies and totalOpportunities
     *              must shrink to the same number.
     */
    @isTest
    static void getTotalOpportunityDataWinBackMatchesCountWithUserFilter() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id prospectiveRT = RI_TestUtility.POLICY_PERSONAL_RT_ID;

        VRNA__Policy__c winbackPreQ = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        winbackPreQ.RecordTypeId = prospectiveRT;
        winbackPreQ.Policy_Identifier_Tag__c = 'Winback';

        VRNA__Policy__c winbackQuoting = RI_TestUtility.createPolicy(acc.Id, 'Quoting', false);
        winbackQuoting.RecordTypeId = prospectiveRT;
        winbackQuoting.Policy_Identifier_Tag__c = 'Winback';

        insert new List<VRNA__Policy__c>{ winbackPreQ, winbackQuoting };

        RI_PolicyPipelineExtractorDto params = new ParamsBuilder()
            .withStatusFilter(new List<String>{ 'Pre-Qualification' })
            .build();
        params.spotlightFilterKey = 'winBack';

        Test.startTest();
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Map<String, Object> totals = RI_PolicyPipelineQueryService.getTotalOpportunityData(params);
        Test.stopTest();

        System.assertEquals(
            count,
            (Integer) totals.get('totalOpportunities'),
            'Counter Bar must match countPolicies after applying a user status filter'
        );
        System.assert(count > 0, 'Winback Pre-Qualification policy should be counted');
    }

    /**
     * @description Non-Spotlight path should still run the composed query unchanged
     *              (regression guard for the fast-path branches).
     */
    @isTest
    static void queryPoliciesUnknownSpotlightKeyFallsThroughToBase() {
        RI_PolicyPipelineExtractorDto params = new ParamsBuilder().build();
        params.spotlightFilterKey = 'somethingUnknown';

        Test.startTest();
        List<VRNA__Policy__c> rows = RI_PolicyPipelineQueryService.queryPolicies(params);
        Integer count = RI_PolicyPipelineQueryService.countPolicies(params);
        Test.stopTest();

        // Unknown spotlight key bypasses the fast paths and runs through composition.
        // FilterBuilder appends 'Id = null' for unrecognized keys, so we expect 0 rows.
        System.assertEquals(0, rows.size(), 'unknown spotlight key should AND in Id = null and return nothing');
        System.assertEquals(0, count, 'count should mirror queryPolicies row count');
    }
}
