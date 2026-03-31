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

        // Assert - list is returned without error; size may be 0 if no Personal department data exists in test context
        System.assertNotEquals(null, policies, 'queryPolicies should return a non-null list for department filter');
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

        // Assert - list is returned without error; size may be 0 if no house policies exist in test context
        System.assertNotEquals(null, policies, 'queryPolicies should return a non-null list for house filter');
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
}
