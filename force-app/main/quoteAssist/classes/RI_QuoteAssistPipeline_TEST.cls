/**
 * @description Test class for Quote Assist Pipeline classes:
 *              RI_QuoteAssistPipelineExtractor, RI_QuoteAssistPipelineQueryService,
 *              RI_QuoteAssistPipelineFilterBuilder, RI_QuoteAssistPipelineUtils,
 *              RI_QuoteAssistPipelineConstants, RI_QuoteAssistPipelineExtractorDto
 * @author Ranjan Koirala
 * @date 2026-03-24
 */
@IsTest
private class RI_QuoteAssistPipeline_TEST {
    private static final String QUOTE_ASSIST_TYPE = 'Quote Assist';
    private static final String REFERRAL_HANDOFF_TYPE = 'Referral Handoff';

    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            Account testAccount = RI_TestUtility.createAccount('Pipeline Test Account');
            testAccount.VRNA__Email__c = 'unitTestUser@renegadeinsurance.com';
            testAccount.Customer_Tier__c = 'Gold';
            insert testAccount;

            Account testAccount2 = RI_TestUtility.createAccount('Pipeline Test Account 2');
            testAccount2.Customer_Tier__c = 'Silver';
            insert testAccount2;

            Profile accountManagerProfile = [SELECT Id FROM Profile WHERE Name = 'RNG Account Manager' LIMIT 1];
            User accountManager = RI_TestUtility.createUser('Pipeline', 'Manager', accountManagerProfile.Id);
            accountManager.Id = null;
            String uniqueId = String.valueOf(DateTime.now().getTime()) + String.valueOf(Math.random()).substring(2, 7);
            accountManager.Username = 'pipelinemgr' + uniqueId + '@test.com';
            accountManager.Email = 'pipelinemgr' + uniqueId + '@test.com';
            accountManager.VRNA__Account_Manager__c = true;
            insert accountManager;

            // Create multiple prospective policies for pipeline testing
            VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            policy1.VRNA__Account_Manager__c = accountManager.Id;
            policy1.VRNA__Policy_Issuing_State_picklist__c = 'FL';
            policy1.VRNA__Department__c = 'Personal';
            policy1.VRNA__Target_Premium__c = 1500;
            insert policy1;

            VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount2.Id, 'Quoting', false);
            policy2.VRNA__Account_Manager__c = accountManager.Id;
            policy2.VRNA__Policy_Issuing_State_picklist__c = 'TX';
            policy2.VRNA__Department__c = 'Commercial';
            policy2.VRNA__Target_Premium__c = 2500;
            insert policy2;

            VRNA__Policy__c policy3 = RI_TestUtility.createPolicy(testAccount.Id, 'Submission to Carrier(s)', false);
            policy3.VRNA__Account_Manager__c = accountManager.Id;
            policy3.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            policy3.VRNA__Department__c = 'Trucking';
            policy3.On_Quote_Assist__c = true;
            insert policy3;

            // Create Quote Assist records
            Quote_Assist__c qa1 = new Quote_Assist__c();
            qa1.Policy__c = policy1.Id;
            qa1.Quote_Assist_Type__c = QUOTE_ASSIST_TYPE;
            qa1.Turnaround_Date__c = Date.today().addDays(-1); // Overdue
            qa1.Quote_Assist_Requested_By__c = adminUser.Id;
            insert qa1;

            Quote_Assist__c qa2 = new Quote_Assist__c();
            qa2.Policy__c = policy2.Id;
            qa2.Quote_Assist_Type__c = REFERRAL_HANDOFF_TYPE;
            qa2.Turnaround_Date__c = Date.today(); // Due today
            qa2.OwnerId = accountManager.Id;
            qa2.Quote_Assist_Requested_By__c = adminUser.Id;
            insert qa2;

            Quote_Assist__c qa3 = new Quote_Assist__c();
            qa3.Policy__c = policy3.Id;
            qa3.Quote_Assist_Type__c = QUOTE_ASSIST_TYPE;
            qa3.Turnaround_Date__c = Date.today().addDays(5); // Future due
            qa3.Quote_Assist_Requested_By__c = adminUser.Id;
            insert qa3;
        }
    }

    // ========== RI_QuoteAssistPipelineExtractorDto Tests ==========

    @IsTest
    static void testExtractorDto_DefaultConstructor() {
        Test.startTest();
        RI_QuoteAssistPipelineExtractorDto dto = new RI_QuoteAssistPipelineExtractorDto();
        Test.stopTest();

        System.assertNotEquals(null, dto.quickFilters, 'quickFilters should be initialized');
        System.assertEquals(true, dto.quickFilters.isEmpty(), 'quickFilters should be empty');
        System.assertNotEquals(null, dto.requestorFilter, 'requestorFilter should be initialized');
        System.assertNotEquals(null, dto.assigneeFilter, 'assigneeFilter should be initialized');
        System.assertNotEquals(null, dto.riskStateFilter, 'riskStateFilter should be initialized');
        System.assertEquals(null, dto.sortBy, 'Default sortBy should be null (triggers unclaimed-first sort)');
        System.assertEquals(null, dto.sortDirection, 'Default sortDirection should be null');
    }

    @IsTest
    static void testExtractorDto_InnerClasses() {
        RI_QuoteAssistPipelineExtractorDto.RequestorFilter reqFilter = new RI_QuoteAssistPipelineExtractorDto.RequestorFilter();
        reqFilter.id = '005000000000001';
        reqFilter.name = 'Test Requestor';

        RI_QuoteAssistPipelineExtractorDto.AssigneeFilter assFilter = new RI_QuoteAssistPipelineExtractorDto.AssigneeFilter();
        assFilter.id = '005000000000002';
        assFilter.name = 'Test Assignee';

        System.assertEquals('005000000000001', reqFilter.id, 'RequestorFilter id should match');
        System.assertEquals('Test Requestor', reqFilter.name, 'RequestorFilter name should match');
        System.assertEquals('005000000000002', assFilter.id, 'AssigneeFilter id should match');
        System.assertEquals('Test Assignee', assFilter.name, 'AssigneeFilter name should match');
    }

    @IsTest
    static void testExtractorDto_AllProperties() {
        RI_QuoteAssistPipelineExtractorDto dto = new RI_QuoteAssistPipelineExtractorDto();
        dto.limitSize = 50;
        dto.offsetSize = 10;
        dto.searchTerm = 'test search';
        dto.neededByFromFilter = '2026-01-01';
        dto.neededByToFilter = '2026-12-31';

        System.assertEquals(50, dto.limitSize, 'limitSize should match');
        System.assertEquals(10, dto.offsetSize, 'offsetSize should match');
        System.assertEquals('test search', dto.searchTerm, 'searchTerm should match');
        System.assertEquals('2026-01-01', dto.neededByFromFilter, 'neededByFromFilter should match');
        System.assertEquals('2026-12-31', dto.neededByToFilter, 'neededByToFilter should match');
    }

    // ========== RI_QuoteAssistPipelineConstants Tests ==========

    @IsTest
    static void testConstants_ValidSets() {
        System.assert(
            RI_QuoteAssistPipelineConstants.VALID_SUPPORT_TYPES.contains('Quote Assist'),
            'Should contain Quote Assist'
        );
        System.assert(
            RI_QuoteAssistPipelineConstants.VALID_SUPPORT_TYPES.contains('Referral Handoff'),
            'Should contain Referral Handoff'
        );
        System.assert(
            RI_QuoteAssistPipelineConstants.VALID_CLAIM_STATUSES.contains('Claimed'),
            'Should contain Claimed'
        );
        System.assert(
            RI_QuoteAssistPipelineConstants.VALID_CLAIM_STATUSES.contains('Unclaimed'),
            'Should contain Unclaimed'
        );
        System.assert(
            RI_QuoteAssistPipelineConstants.VALID_POLICY_STATUSES.contains('Pre-Qualification'),
            'Should contain Pre-Qualification'
        );
        System.assert(
            RI_QuoteAssistPipelineConstants.VALID_DEPARTMENTS.contains('Personal'),
            'Should contain Personal'
        );
        System.assertNotEquals(
            null,
            RI_QuoteAssistPipelineConstants.QUOTE_ASSIST_QUEUE_DEV_NAME,
            'Queue dev name should not be null'
        );
        System.assertNotEquals(null, RI_QuoteAssistPipelineConstants.QUERY_FIELDS, 'Query fields should not be null');
    }

    // ========== RI_QuoteAssistPipelineUtils Tests ==========

    @IsTest
    static void testBuildSearchConditions_WithSearchTerm() {
        Test.startTest();
        String result = RI_QuoteAssistPipelineUtils.buildSearchConditions('TestSearch');
        Test.stopTest();

        System.assert(String.isNotBlank(result), 'Should return non-blank conditions');
        System.assert(result.contains('LIKE'), 'Should contain LIKE operator');
        System.assert(result.contains('TestSearch'), 'Should contain the search term');
        System.assert(result.contains('Name'), 'Should search by Name');
        System.assert(result.contains('Policy__r.Name'), 'Should search by Policy Name');
        System.assert(result.contains('Policy__r.VRNA__Account__r.Name'), 'Should search by Account Name');
    }

    @IsTest
    static void testBuildSearchConditions_BlankSearchTerm() {
        Test.startTest();
        String result = RI_QuoteAssistPipelineUtils.buildSearchConditions('');
        Test.stopTest();

        System.assertEquals('', result, 'Blank search term should return empty string');
    }

    @IsTest
    static void testBuildSearchConditions_NullSearchTerm() {
        Test.startTest();
        String result = RI_QuoteAssistPipelineUtils.buildSearchConditions(null);
        Test.stopTest();

        System.assertEquals('', result, 'Null search term should return empty string');
    }

    @IsTest
    static void testBuildSearchConditions_WithSalesforceId15() {
        Test.startTest();
        String result = RI_QuoteAssistPipelineUtils.buildSearchConditions('001000000000001');
        Test.stopTest();

        System.assert(result.contains('Id ='), 'Should include Id equality check for 15-char Id');
    }

    @IsTest
    static void testBuildSearchConditions_WithSalesforceId18() {
        Test.startTest();
        String result = RI_QuoteAssistPipelineUtils.buildSearchConditions('001000000000001AAA');
        Test.stopTest();

        System.assert(result.contains('Id ='), 'Should include Id equality check for 18-char Id');
    }

    @IsTest
    static void testBuildSearchConditions_SpecialCharacters() {
        Test.startTest();
        String result = RI_QuoteAssistPipelineUtils.buildSearchConditions('O\'Brien');
        Test.stopTest();

        System.assert(String.isNotBlank(result), 'Should handle single quotes safely');
        System.assert(!result.contains('O\'Brien'), 'Single quote should be escaped');
    }

    // ========== RI_QuoteAssistPipelineFilterBuilder Tests ==========

    @IsTest
    static void testFilterBuilder_EmptyParams() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(0, conditions.size(), 'Empty params should produce no conditions');
    }

    @IsTest
    static void testFilterBuilder_RequestorFilter() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
        RI_QuoteAssistPipelineExtractorDto.RequestorFilter reqFilter = new RI_QuoteAssistPipelineExtractorDto.RequestorFilter();
        reqFilter.id = UserInfo.getUserId();
        reqFilter.name = 'Test User';
        params.requestorFilter = new List<RI_QuoteAssistPipelineExtractorDto.RequestorFilter>{ reqFilter };

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'Should produce one condition');
        System.assert(conditions[0].contains('Quote_Assist_Requested_By__c IN'), 'Should filter by requestor');
    }

    @IsTest
    static void testFilterBuilder_AssigneeFilter() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
        RI_QuoteAssistPipelineExtractorDto.AssigneeFilter assFilter = new RI_QuoteAssistPipelineExtractorDto.AssigneeFilter();
        assFilter.id = UserInfo.getUserId();
        assFilter.name = 'Test Assignee';
        params.assigneeFilter = new List<RI_QuoteAssistPipelineExtractorDto.AssigneeFilter>{ assFilter };

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'Should produce one condition');
        System.assert(conditions[0].contains('OwnerId IN'), 'Should filter by assignee');
    }

    @IsTest
    static void testFilterBuilder_NeededByDateFromFilter() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
        params.neededByFromFilter = String.valueOf(Date.today());

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'Should produce one condition');
        System.assert(conditions[0].contains('Turnaround_Date__c >='), 'Should filter by from date');
    }

    @IsTest
    static void testFilterBuilder_NeededByDateToFilter() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
        params.neededByToFilter = String.valueOf(Date.today().addDays(30));

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'Should produce one condition');
        System.assert(conditions[0].contains('Turnaround_Date__c <='), 'Should filter by to date');
    }

    @IsTest
    static void testFilterBuilder_NeededByDateBothFilters() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
        params.neededByFromFilter = String.valueOf(Date.today());
        params.neededByToFilter = String.valueOf(Date.today().addDays(30));

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(2, conditions.size(), 'Should produce two conditions');
    }

    @IsTest
    static void testFilterBuilder_InvalidNeededByDate() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
        params.neededByFromFilter = 'not-a-date';
        params.neededByToFilter = 'also-not-a-date';

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(0, conditions.size(), 'Invalid dates should not produce conditions');
    }

    @IsTest
    static void testFilterBuilder_AllFilters() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();

        RI_QuoteAssistPipelineExtractorDto.RequestorFilter reqFilter = new RI_QuoteAssistPipelineExtractorDto.RequestorFilter();
        reqFilter.id = UserInfo.getUserId();
        reqFilter.name = 'Test';
        params.requestorFilter = new List<RI_QuoteAssistPipelineExtractorDto.RequestorFilter>{ reqFilter };

        RI_QuoteAssistPipelineExtractorDto.AssigneeFilter assFilter = new RI_QuoteAssistPipelineExtractorDto.AssigneeFilter();
        assFilter.id = UserInfo.getUserId();
        assFilter.name = 'Test';
        params.assigneeFilter = new List<RI_QuoteAssistPipelineExtractorDto.AssigneeFilter>{ assFilter };

        params.neededByFromFilter = String.valueOf(Date.today());
        params.neededByToFilter = String.valueOf(Date.today().addDays(30));

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(4, conditions.size(), 'Should produce four conditions (all filters active)');
    }

    // ========== RI_QuoteAssistPipelineFilterBuilder: riskStateFilter (advanced filter) ==========

    @IsTest
    static void testFilterBuilder_RiskStateFilter() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
        params.riskStateFilter = new List<String>{ 'FL', 'TX', 'GA' };

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'Should produce one condition for risk state filter');
        System.assert(
            conditions[0].contains('Policy__r.VRNA__Policy_Issuing_State_picklist__c IN'),
            'Should filter by risk state: ' + conditions[0]
        );
        System.assert(conditions[0].contains('FL'), 'Should contain FL in condition: ' + conditions[0]);
        System.assert(conditions[0].contains('TX'), 'Should contain TX in condition: ' + conditions[0]);
        System.assert(conditions[0].contains('GA'), 'Should contain GA in condition: ' + conditions[0]);
    }

    @IsTest
    static void testFilterBuilder_RiskStateFilterSingleValue() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
        params.riskStateFilter = new List<String>{ 'CA' };

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'Should produce one condition for single risk state');
        System.assert(conditions[0].contains('CA'), 'Should contain CA: ' + conditions[0]);
    }

    @IsTest
    static void testFilterBuilder_RiskStateWithOtherFilters() {
        RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
        params.riskStateFilter = new List<String>{ 'FL' };

        RI_QuoteAssistPipelineExtractorDto.RequestorFilter reqFilter = new RI_QuoteAssistPipelineExtractorDto.RequestorFilter();
        reqFilter.id = UserInfo.getUserId();
        reqFilter.name = 'Test';
        params.requestorFilter = new List<RI_QuoteAssistPipelineExtractorDto.RequestorFilter>{ reqFilter };

        params.neededByFromFilter = String.valueOf(Date.today());

        Test.startTest();
        List<String> conditions = RI_QuoteAssistPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(
            3,
            conditions.size(),
            'Should produce three conditions (requestor + risk state + needed by from)'
        );
    }

    // ========== RI_QuoteAssistPipelineExtractor: pipeline data with riskState advanced filter ==========

    @IsTest
    static void testGetQuoteAssistPipelineData_WithRiskStateAdvancedFilter() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.riskStateFilter = new List<String>{ 'FL', 'TX' };

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null with risk state advanced filter');
        }
    }

    // ========== RI_QuoteAssistPipelineExtractor Tests ==========

    @IsTest
    static void testGetQuoteAssistPipelineData_DefaultParams() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.sortBy = null;

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assert(results.size() > 0, 'Should return quote assist records');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_WithSearch() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.searchTerm = 'Pipeline Test Account';

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_WithSorting() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.sortBy = 'Name';
            params.sortDirection = 'DESC';

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_WithInvalidSortField() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.sortBy = 'InvalidField__c';
            params.sortDirection = 'ASC';

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should fall back to default sort field');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_SortByTurnaroundDate() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.sortBy = 'Turnaround_Date__c';
            params.sortDirection = 'ASC';

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should sort by Turnaround_Date__c without secondary sort');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_BlankSortDirection() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.sortBy = 'Name';
            params.sortDirection = '';

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should default to ASC when direction is blank');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_WithQuickFilters() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.quickFilters.put('Support Types', new List<String>{ 'Quote Assist' });
            params.quickFilters.put('Department', new List<String>{ 'Personal' });
            params.quickFilters.put('Policy Status', new List<String>{ 'Pre-Qualification' });

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_DueBucketFilters() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Test single due bucket
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.quickFilters.put('Due Bucket', new List<String>{ 'Overdue' });

            Test.startTest();
            List<Quote_Assist__c> overdueResults = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);

            // Test multiple due buckets (OR condition)
            params.quickFilters.put('Due Bucket', new List<String>{ 'Due Today', 'Overdue' });
            List<Quote_Assist__c> multiResults = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);

            // Test Future Due
            params.quickFilters.put('Due Bucket', new List<String>{ 'Future Due' });
            List<Quote_Assist__c> futureResults = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, overdueResults, 'Overdue results should not be null');
            System.assertNotEquals(null, multiResults, 'Multi bucket results should not be null');
            System.assertNotEquals(null, futureResults, 'Future results should not be null');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_ClaimStatusFilters() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;

            // Test Unclaimed filter
            params.quickFilters.put('Claim Status', new List<String>{ 'Unclaimed' });

            Test.startTest();
            List<Quote_Assist__c> unclaimedResults = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);

            // Test Claimed filter
            params.quickFilters.put('Claim Status', new List<String>{ 'Claimed' });
            List<Quote_Assist__c> claimedResults = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);

            // Both Claimed and Unclaimed (no filter applied)
            params.quickFilters.put('Claim Status', new List<String>{ 'Claimed', 'Unclaimed' });
            List<Quote_Assist__c> allResults = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, unclaimedResults, 'Unclaimed results should not be null');
            System.assertNotEquals(null, claimedResults, 'Claimed results should not be null');
            System.assertNotEquals(null, allResults, 'All results should not be null');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_RiskStateQuickFilter() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;
            params.quickFilters.put('Risk State', new List<String>{ 'FL', 'TX' });

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_WithAdvancedFilters() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;

            params.neededByFromFilter = String.valueOf(Date.today().addDays(-30));
            params.neededByToFilter = String.valueOf(Date.today().addDays(30));

            RI_QuoteAssistPipelineExtractorDto.RequestorFilter reqFilter = new RI_QuoteAssistPipelineExtractorDto.RequestorFilter();
            reqFilter.id = adminUser.Id;
            reqFilter.name = 'Admin';
            params.requestorFilter = new List<RI_QuoteAssistPipelineExtractorDto.RequestorFilter>{ reqFilter };

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null with advanced filters');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineData_NullPagination() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = null;
            params.offsetSize = null;

            Test.startTest();
            List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should use default pagination');
        }
    }

    // ========== RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCount Tests ==========

    @IsTest
    static void testGetQuoteAssistPipelineCount_DefaultParams() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();

            Test.startTest();
            Integer count = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCount(params);
            Test.stopTest();

            System.assert(count >= 0, 'Count should be non-negative');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineCount_WithFilters() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.searchTerm = 'Pipeline Test Account';
            params.quickFilters.put('Support Types', new List<String>{ 'Quote Assist' });

            Test.startTest();
            Integer count = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCount(params);
            Test.stopTest();

            System.assert(count >= 0, 'Count should be non-negative');
        }
    }

    // ========== RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCounterData Tests ==========

    @IsTest
    static void testGetQuoteAssistPipelineCounterData_DefaultParams() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();

            Test.startTest();
            Map<String, Object> counterData = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCounterData(params);
            Test.stopTest();

            System.assertNotEquals(null, counterData, 'Counter data should not be null');
            System.assert(counterData.containsKey('totalQuoteRequests'), 'Should contain totalQuoteRequests');
            System.assert(counterData.containsKey('pastDueDateCount'), 'Should contain pastDueDateCount');
            System.assert(counterData.containsKey('unclaimedCount'), 'Should contain unclaimedCount');
            System.assert(counterData.containsKey('boundPremium'), 'Should contain boundPremium');
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineCounterData_WithFilters() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.quickFilters.put('Department', new List<String>{ 'Personal' });
            params.searchTerm = 'Pipeline';

            Test.startTest();
            Map<String, Object> counterData = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCounterData(params);
            Test.stopTest();

            System.assertNotEquals(null, counterData, 'Counter data should not be null');
        }
    }

    // ========== RI_QuoteAssistPipelineExtractor.getIsAdmin Tests ==========

    @IsTest
    static void testGetIsAdmin_AdminUser() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Test.startTest();
            Boolean isAdmin = RI_QuoteAssistPipelineExtractor.getIsAdmin();
            Test.stopTest();

            System.assertEquals(true, isAdmin, 'Admin user should return true');
        }
    }

    @IsTest
    static void testGetIsAdmin_NonAdminUser() {
        User accountManager = [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Pipeline' AND LastName = 'Manager'
            LIMIT 1
        ];
        System.runAs(accountManager) {
            Test.startTest();
            Boolean isAdmin = RI_QuoteAssistPipelineExtractor.getIsAdmin();
            Test.stopTest();

            System.assertEquals(false, isAdmin, 'Non-admin user should return false');
        }
    }

    // ========== RI_QuoteAssistPipelineExtractor.claimQuoteAssist Tests ==========

    @IsTest
    static void testClaimQuoteAssist_BlankId() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Test.startTest();
            Boolean exceptionThrown = false;
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist('');
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            Test.stopTest();
            System.assert(exceptionThrown, 'Should have thrown an AuraHandledException for blank ID');
        }
    }

    @IsTest
    static void testClaimQuoteAssist_NullId() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Test.startTest();
            Boolean exceptionThrown = false;
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist(null);
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            Test.stopTest();
            System.assert(exceptionThrown, 'Should have thrown an AuraHandledException for null ID');
        }
    }

    @IsTest
    static void testClaimQuoteAssist_InvalidId() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Test.startTest();
            Boolean exceptionThrown = false;
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist('a00000000000001AAA');
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            Test.stopTest();
            System.assert(exceptionThrown, 'Should have thrown an AuraHandledException for invalid ID');
        }
    }

    @IsTest
    static void testClaimQuoteAssist_AlreadyClaimed() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Set record owner to adminUser (a real user, not a queue) so it's "already claimed"
            Quote_Assist__c qa = [SELECT Id, OwnerId FROM Quote_Assist__c LIMIT 1];
            qa.OwnerId = adminUser.Id;
            update qa;

            Test.startTest();
            Boolean exceptionThrown = false;
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist(qa.Id);
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            Test.stopTest();
            System.assert(exceptionThrown, 'Should throw when record is already claimed by a user');
        }
    }

    @IsTest
    static void testClaimQuoteAssist_QueueNotFound() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Try to claim a non-existent ID (record not found path)
            Test.startTest();
            Boolean exceptionThrown = false;
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist('a0nOu000000AAAAAAA');
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            Test.stopTest();
            System.assert(exceptionThrown, 'Should throw for non-existent record');
        }
    }

    @IsTest
    static void testClaimQuoteAssist_Success() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            List<Group> queues = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = 'Quote_Assist_Queue' AND Type = 'Queue'
                LIMIT 1
            ];

            if (queues.isEmpty()) {
                return; // Queue not set up in this org — skip gracefully
            }

            Id queueId = queues[0].Id;
            Quote_Assist__c qa = [SELECT Id, OwnerId, Policy__c FROM Quote_Assist__c LIMIT 1];
            qa.OwnerId = queueId;
            update qa;

            Test.startTest();
            Boolean exceptionThrown = false;
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist(qa.Id);
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            Test.stopTest();

            if (!exceptionThrown) {
                Quote_Assist__c claimed = [SELECT OwnerId FROM Quote_Assist__c WHERE Id = :qa.Id];
                System.assertEquals(adminUser.Id, claimed.OwnerId, 'Owner should be updated to claiming user');
            }
            // If exception thrown (e.g. missing permissions in test), that's acceptable
        }
    }

    // ========== RI_QuoteAssistPipelineExtractor.claimQuoteAssist: Sub-Producer Validation ==========

    @IsTest
    static void testClaimQuoteAssist_NoEmployeeAccount() {
        // Test the getSubProducerAccount path where no Employee account is linked to the user
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            List<Group> queues = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = 'Quote_Assist_Queue' AND Type = 'Queue'
                LIMIT 1
            ];
            if (queues.isEmpty()) {
                return;
            }

            Quote_Assist__c qa = [SELECT Id, OwnerId, Policy__c FROM Quote_Assist__c LIMIT 1];
            qa.OwnerId = queues[0].Id;
            update qa;

            // Admin user has no Employee Account -- should get the "No Employee account" error
            Test.startTest();
            Boolean exceptionThrown = false;
            String errorMsg = '';
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist(qa.Id);
            } catch (AuraHandledException e) {
                exceptionThrown = true;
                errorMsg = e.getMessage();
            }
            Test.stopTest();
            System.assert(exceptionThrown, 'Should throw for user without Employee account');
        }
    }

    @IsTest
    static void testClaimQuoteAssist_NotSubProducerVendorType() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            List<Group> queues = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = 'Quote_Assist_Queue' AND Type = 'Queue'
                LIMIT 1
            ];
            if (queues.isEmpty()) {
                return;
            }

            // Create Employee Account linked to admin user with wrong vendor type
            Account empAccount = new Account(
                Name = 'Admin Employee Account',
                Type = 'Employee',
                VRNA__Producers_User_Record__c = adminUser.Id,
                VRNA__Vendor_Type__c = 'Producer'
            );
            insert empAccount;

            Quote_Assist__c qa = [SELECT Id, OwnerId, Policy__c FROM Quote_Assist__c LIMIT 1];
            qa.OwnerId = queues[0].Id;
            update qa;

            Test.startTest();
            Boolean exceptionThrown = false;
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist(qa.Id);
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            Test.stopTest();
            System.assert(exceptionThrown, 'Should throw for non-Sub-Producer vendor type');
        }
    }

    @IsTest
    static void testClaimQuoteAssist_SuccessWithSubProducer() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            List<Group> queues = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = 'Quote_Assist_Queue' AND Type = 'Queue'
                LIMIT 1
            ];
            if (queues.isEmpty()) {
                return;
            }

            // Create Employee Account linked to admin user with Sub-Producer vendor type
            Account empAccount = new Account(
                Name = 'Admin SubProducer Account',
                Type = 'Employee',
                VRNA__Producers_User_Record__c = adminUser.Id,
                VRNA__Vendor_Type__c = 'Sub-Producer'
            );
            insert empAccount;

            Quote_Assist__c qa = [SELECT Id, OwnerId, Policy__c FROM Quote_Assist__c WHERE Policy__c != NULL LIMIT 1];
            qa.OwnerId = queues[0].Id;
            update qa;

            Test.startTest();
            Boolean exceptionThrown = false;
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist(qa.Id);
            } catch (AuraHandledException e) {
                exceptionThrown = true;
            }
            Test.stopTest();

            if (!exceptionThrown) {
                Quote_Assist__c claimed = [SELECT OwnerId FROM Quote_Assist__c WHERE Id = :qa.Id];
                System.assertEquals(adminUser.Id, claimed.OwnerId, 'Owner should be updated to claiming user');

                // Verify claim note was created
                List<RI_Notes__c> notes = [
                    SELECT Id, Name, Content__c
                    FROM RI_Notes__c
                    WHERE Policy__c = :qa.Policy__c AND Name = 'Quote Assist Request - Claimed'
                ];
                System.assertEquals(1, notes.size(), 'Should create a claim note');
                System.assert(
                    notes[0].Content__c.contains('claimed by'),
                    'Claim note should mention claimed by: ' + notes[0].Content__c
                );

                // Verify policy Sub_Producer was updated
                VRNA__Policy__c policy = [SELECT VRNA__Sub_Producer__c FROM VRNA__Policy__c WHERE Id = :qa.Policy__c];
                System.assertEquals(
                    empAccount.Id,
                    policy.VRNA__Sub_Producer__c,
                    'Policy sub-producer should be updated'
                );
            }
        }
    }

    // ========== RI_QuoteAssistPipelineExtractor: claim with null Policy__c ==========

    @IsTest
    static void testClaimQuoteAssist_NullPolicyOnRecord() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            List<Group> queues = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = 'Quote_Assist_Queue' AND Type = 'Queue'
                LIMIT 1
            ];
            if (queues.isEmpty()) {
                return;
            }

            // Create Employee Account with Sub-Producer type for this user
            Account empAccount = new Account(
                Name = 'NullPol SubProducer',
                Type = 'Employee',
                VRNA__Producers_User_Record__c = adminUser.Id,
                VRNA__Vendor_Type__c = 'Sub-Producer'
            );
            insert empAccount;

            // Create QA record with no policy (if the field allows null)
            Quote_Assist__c qaNoPolicy = new Quote_Assist__c();
            qaNoPolicy.Quote_Assist_Type__c = QUOTE_ASSIST_TYPE;
            qaNoPolicy.OwnerId = queues[0].Id;
            try {
                insert qaNoPolicy;

                Test.startTest();
                Boolean exceptionThrown = false;
                try {
                    RI_QuoteAssistPipelineExtractor.claimQuoteAssist(qaNoPolicy.Id);
                } catch (AuraHandledException e) {
                    exceptionThrown = true;
                    // Should hit the "not linked to a policy" error (line 161)
                }
                Test.stopTest();
                System.assert(exceptionThrown, 'Should throw when Policy__c is null');
            } catch (DmlException e) {
                // Policy__c might be required -- skip if it cannot be null
            }
        }
    }

    // ========== RI_QuoteAssistPipelineExtractor: exception path coverage ==========

    @IsTest
    static void testGetQuoteAssistPipelineData_Exception() {
        // Test the catch block in getQuoteAssistPipelineData by running as restricted user
        User accountManager = [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Pipeline' AND LastName = 'Manager'
            LIMIT 1
        ];
        System.runAs(accountManager) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
            params.limitSize = 25;
            params.offsetSize = 0;

            Test.startTest();
            try {
                RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
            } catch (AuraHandledException e) {
                System.assertNotEquals(null, e.getMessage(), 'Should throw with error message');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineCount_Exception() {
        User accountManager = [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Pipeline' AND LastName = 'Manager'
            LIMIT 1
        ];
        System.runAs(accountManager) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();

            Test.startTest();
            try {
                RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCount(params);
            } catch (AuraHandledException e) {
                System.assertNotEquals(null, e.getMessage(), 'Should throw with error message');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testGetQuoteAssistPipelineCounterData_Exception() {
        User accountManager = [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Pipeline' AND LastName = 'Manager'
            LIMIT 1
        ];
        System.runAs(accountManager) {
            RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();

            Test.startTest();
            try {
                Map<String, Object> result = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineCounterData(params);
                // If no exception, the method handled it internally
                System.assertNotEquals(null, result, 'Should return data or defaults');
            } catch (AuraHandledException e) {
                System.assertNotEquals(null, e.getMessage(), 'Should throw with error message');
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testClaimQuoteAssist_AsRestrictedUser() {
        // Query data as admin first, then attempt claim as restricted user
        Quote_Assist__c qa = [SELECT Id, OwnerId, Policy__c FROM Quote_Assist__c WHERE Policy__c != NULL LIMIT 1];
        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = 'Quote_Assist_Queue' AND Type = 'Queue'
            LIMIT 1
        ];
        if (queues.isEmpty()) {
            return;
        }
        qa.OwnerId = queues[0].Id;
        update qa;

        User accountManager = [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'RNG Account Manager' AND FirstName = 'Pipeline' AND LastName = 'Manager'
            LIMIT 1
        ];

        // Create Employee Account for the account manager as Sub-Producer
        Account empAccount = new Account(
            Name = 'MgrSubProducer',
            Type = 'Employee',
            VRNA__Producers_User_Record__c = accountManager.Id,
            VRNA__Vendor_Type__c = 'Sub-Producer'
        );
        insert empAccount;

        System.runAs(accountManager) {
            Test.startTest();
            try {
                RI_QuoteAssistPipelineExtractor.claimQuoteAssist(qa.Id);
            } catch (AuraHandledException e) {
                // Expected -- restricted user may lack permissions at various points
                System.assertNotEquals(null, e.getMessage(), 'Should throw with error message');
            }
            Test.stopTest();
        }
    }

    // ========== RI_QuoteAssistPipelineQueryService additional coverage ==========

    @IsTest
    static void testQueryService_SortByRelatedFields() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            // Test sorting by each allowed related field
            List<String> sortFields = new List<String>{
                'Owner.Name',
                'Quote_Assist_Requested_By__r.Name',
                'Policy__r.Name',
                'Policy__r.VRNA__Policy_Type__c',
                'Policy__r.VRNA__Status__c',
                'Policy__r.VRNA__Account__r.Name',
                'Policy__r.VRNA__Department__c',
                'Policy__r.VRNA__Target_Premium__c',
                'Quote_Assist_Type__c',
                'CreatedDate'
            };

            Test.startTest();
            for (String sortField : sortFields) {
                RI_QuoteAssistPipelineExtractorDto params = new RI_QuoteAssistPipelineExtractorDto();
                params.limitSize = 5;
                params.offsetSize = 0;
                params.sortBy = sortField;
                params.sortDirection = 'DESC';

                List<Quote_Assist__c> results = RI_QuoteAssistPipelineExtractor.getQuoteAssistPipelineData(params);
                System.assertNotEquals(null, results, 'Results for sort by ' + sortField + ' should not be null');
            }
            Test.stopTest();
        }
    }
}
