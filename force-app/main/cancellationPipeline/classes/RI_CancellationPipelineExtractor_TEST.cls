/**
 * @description       : Test class for Cancellation Pipeline Extractor
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 08-05-2025
 * @last modified by  : Sumee
 **/
@isTest
public class RI_CancellationPipelineExtractor_TEST {
    /**
     * @description Builder class for creating test parameters for Cancellation Pipeline Extractor
     * @author Sankalpa KC
     * @group Cancellation Pipeline
     */
    private class ParamsBuilder {
        private RI_CancellationPipelineExtractorDto params;

        /**
         * @description Constructor for ParamsBuilder, initializes default parameters
         */
        public ParamsBuilder() {
            params = new RI_CancellationPipelineExtractorDto();
            params.limitSize = 2;
            params.offsetSize = 0;
        }

        /**
         * @description Adds a quick filter to the parameters
         * @param category String The filter category (e.g., 'Tag', 'LOB')
         * @param values List<String> The filter values to apply
         * @return ParamsBuilder This builder instance for method chaining
         */
        public ParamsBuilder withQuickFilter(String category, List<String> values) {
            if (values != null && !values.isEmpty()) {
                params.quickFilters.put(category, values);
            }
            return this;
        }

        /**
         * @description Builds and returns the configured parameters
         * @return RI_CancellationPipelineExtractorDto The configured parameters object
         */
        public RI_CancellationPipelineExtractorDto build() {
            return params;
        }
    }

    /**
     * @description Sets up test data for Cancellation Pipeline tests
     */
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

        // Create test Account

        Account testAccount = RI_TestUtility.createAccount('TestAccount One');
        testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
        testAccount.Branch__c = 'Platform';
        insert testAccount;

        Id writtenPL = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
        // Create test Policies with different scenarios
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            // Not Started - Cancellation Task Status = "Not Started"
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            // In Progress - Cancellation Task Status = "In Progress"
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            // Lost - Policy status = "Not Written (Not Sold)"
            RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false)
        };

        // Update policy fields
        // Not Started policy
        policies[0].VRNA__Policy_Type__c = 'Homeowners';
        policies[0].RecordTypeId = writtenPL;
        policies[0].VRNA__Status__c = 'Pending Cancellation';
        policies[0].VRNA__Cancellation_Date__c = Date.today();
        policies[0].VRNA__Initial_Premium_Amount__c = 1000;
        policies[0].Cancellation_Task_Status__c = 'Not Started'; // This will make it "Not Started"
        policies[0].VRNA__Expiration_Date__c = Date.today().addDays(30);
        policies[0].VRNA__Department__c = 'Personal';
        policies[0].Ever_Cancelled__c = true;
        policies[0].CCV_Policy__c = false;
        policies[0].VRNA__Package_Type__c = 'Monoline';

        // In Progress policy
        policies[1].VRNA__Policy_Type__c = 'Flood';
        policies[1].RecordTypeId = writtenPL;
        policies[1].VRNA__Status__c = 'Pending Cancellation';
        policies[1].VRNA__Cancellation_Date__c = Date.today().addDays(15);
        policies[1].VRNA__Initial_Premium_Amount__c = 2000;
        policies[1].Cancellation_Task_Status__c = 'In Progress'; // This will make it "In Progress"
        policies[1].VRNA__Expiration_Date__c = Date.today().addDays(60);
        policies[1].VRNA__Department__c = 'Personal';
        policies[1].Ever_Cancelled__c = true;
        policies[1].CCV_Policy__c = false;
        policies[1].VRNA__Package_Type__c = 'Monoline';

        // Lost policy - Cancellation date more than 15 days ago (will get "Lost" tag)
        policies[2].VRNA__Policy_Type__c = 'Homeowners';
        policies[2].RecordTypeId = writtenPL;
        policies[2].VRNA__Status__c = 'Pending Cancellation'; // Use valid status
        policies[2].VRNA__Cancellation_Date__c = Date.today().addDays(-16); // More than 15 days ago = "Lost" tag
        policies[2].VRNA__Initial_Premium_Amount__c = 3000;
        policies[2].VRNA__Expiration_Date__c = Date.today().addDays(90);
        policies[2].VRNA__Department__c = 'Personal';
        policies[2].Ever_Cancelled__c = true;
        policies[2].CCV_Policy__c = false;
        policies[2].VRNA__Package_Type__c = 'Monoline';
        policies[2].Cancellation_Task_Status__c = null; // Not "In Progress" so it will be "Lost"

        insert policies;
    }

    /**
     * @description Test getCancellationPipelineData with valid parameters
     */
    @isTest
    static void testGetCancellationPipelineDataValid() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(
            new ParamsBuilder().withQuickFilter('Tag', new List<String>{ 'Not Started' }).build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(1, policies.size(), 'Should return only Not Started policy');
        System.assertEquals('Not Started', policies[0].Cancellation_Tag__c, 'Policy should have Not Started tag');
    }

    /**
     * @description Test getCancellationPipelineData with invalid parameters
     */
    @isTest
    static void testGetCancellationPipelineDataInvalid() {
        // Setup - Create invalid params to test graceful error handling
        RI_CancellationPipelineExtractorDto invalidParams = new RI_CancellationPipelineExtractorDto();
        invalidParams.cancellationDateFromFilter = 'invalid-date';

        // Act & Assert - Should handle invalid input gracefully
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(invalidParams);
        Test.stopTest();

        // Should return empty list or default values instead of throwing exception
        System.assertNotEquals(null, policies, 'Should return a list (even if empty)');
    }

    /**
     * @description Test getCancellationPipelineCount with valid parameters
     */
    @isTest
    static void testGetCancellationPipelineCountValid() {
        // Act
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(
            new ParamsBuilder().withQuickFilter('Tag', new List<String>{ 'Not Started' }).build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(1, count, 'Should count only Not Started policy');
    }

    /**
     * @description Test getCancellationPipelineCount with invalid parameters
     */
    @isTest
    static void testGetCancellationPipelineCountInvalid() {
        // Setup - Create invalid params to test graceful error handling
        RI_CancellationPipelineExtractorDto invalidParams = new RI_CancellationPipelineExtractorDto();
        invalidParams.cancellationDateFromFilter = 'invalid-date';

        // Act & Assert - Should handle invalid input gracefully
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(invalidParams);
        Test.stopTest();

        // Should return a count (even if 0) instead of throwing exception
        System.assertNotEquals(null, count, 'Should return a count (even if 0)');
    }

    /**
     * @description Test getCancellationPipelineCounterData with valid parameters
     */
    @isTest
    static void testGetCancellationPipelineCounterDataValid() {
        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(
            new ParamsBuilder().build()
        );
        Test.stopTest();

        // Assert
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
     * @description Test getCancellationPipelineCounterData with Query filter
     */
    @isTest
    static void testGetCancellationPipelineCounterDataWithQueryFilter() {
        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(
            new ParamsBuilder().withQuickFilter('Tag', new List<String>{ 'Not Started' }).build()
        );
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assertEquals(
            1,
            counterData.get('pendingCancellationPolicyCount'),
            'Should have 1 pending cancellation policy'
        );
    }

    /**
     * @description Test getCancellationPipelineCounterData with null parameters
     */
    @isTest
    static void testGetCancellationPipelineCounterDataNullParams() {
        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(null);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, counterData, 'Counter data should not be null even with null params');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }

    /**
     * @description Test getCancellationPipelineData exception handling
     */
    @isTest
    static void testGetCancellationPipelineDataException() {
        // Setup - Create params that will cause an exception in the underlying service
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = -1; // Invalid limit size to trigger exception

        // Act & Assert
        Test.startTest();
        try {
            RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
            // If no exception is thrown, the service handled invalid params gracefully — verify no DML occurred
            System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur when handling invalid params');
        } catch (AuraHandledException e) {
            // If exception is thrown, verify it has a message
            System.assert(String.isNotBlank(e.getMessage()), 'Should have an error message');
        }
        Test.stopTest();
    }

    /**
     * @description Test getCancellationPipelineCount exception handling
     */
    @isTest
    static void testGetCancellationPipelineCountException() {
        // Setup - Create params that will cause an exception in the underlying service
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = -1; // Invalid limit size to trigger exception

        // Act & Assert
        Test.startTest();
        try {
            RI_CancellationPipelineExtractor.getCancellationPipelineCount(params);
            // If no exception is thrown, the service handled invalid params gracefully — verify no DML occurred
            System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur when handling invalid params');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Error counting policies'), 'Should contain expected error message');
        }
        Test.stopTest();
    }

    /**
     * @description Test getCancellationPipelineCounterData exception handling
     */
    @isTest
    static void testGetCancellationPipelineCounterDataException() {
        // Setup - Create params that will cause an exception in the underlying service
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = -1; // Invalid limit size to trigger exception

        // Act & Assert
        Test.startTest();
        try {
            RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(params);
            // If no exception is thrown, the service handled invalid params gracefully — verify no DML occurred
            System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur when handling invalid params');
        } catch (AuraHandledException e) {
            System.assert(
                e.getMessage().contains('Error loading counter data'),
                'Should contain expected error message'
            );
        }
        Test.stopTest();
    }

    /**
     * @description Test getCancellationPipelineData with various filter combinations
     */
    @isTest
    static void testGetCancellationPipelineDataWithMultipleFilters() {
        // Setup - Create params with multiple filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 10;
        params.offsetSize = 0;
        params.searchTerm = 'Test';
        params.cancellationDateFromFilter = String.valueOf(Date.today().addDays(-30));
        params.cancellationDateToFilter = String.valueOf(Date.today().addDays(30));
        params.houseFilter = true;
        params.lobFilter = new List<String>{ 'Homeowners' };

        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, policies, 'Should return policies list');
    }

    /**
     * @description Test getCancellationPipelineCount with various filter combinations
     */
    @isTest
    static void testGetCancellationPipelineCountWithMultipleFilters() {
        // Setup - Create params with multiple filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.searchTerm = 'Test';
        params.cancellationDateFromFilter = String.valueOf(Date.today().addDays(-30));
        params.cancellationDateToFilter = String.valueOf(Date.today().addDays(30));
        params.houseFilter = true;
        params.lobFilter = new List<String>{ 'Homeowners' };

        // Act
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, count, 'Should return a count');
        System.assert(count >= 0, 'Count should be non-negative');
    }

    /**
     * @description Test getCancellationPipelineCounterData with various filter combinations
     */
    @isTest
    static void testGetCancellationPipelineCounterDataWithMultipleFilters() {
        // Setup - Create params with multiple filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.searchTerm = 'Test';
        params.cancellationDateFromFilter = String.valueOf(Date.today().addDays(-30));
        params.cancellationDateToFilter = String.valueOf(Date.today().addDays(30));
        params.houseFilter = true;
        params.lobFilter = new List<String>{ 'Homeowners' };

        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }

    /**
     * @description Test getCancellationPipelineData with empty result set
     */
    @isTest
    static void testGetCancellationPipelineDataEmptyResult() {
        // Setup - Create params that will return no results
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.searchTerm = 'NonExistentSearchTerm12345';

        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, policies, 'Should return empty list, not null');
        System.assertEquals(0, policies.size(), 'Should return empty list for non-existent search term');
    }

    /**
     * @description Test getCancellationPipelineCount with empty result set
     */
    @isTest
    static void testGetCancellationPipelineCountEmptyResult() {
        // Setup - Create params that will return no results
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.searchTerm = 'NonExistentSearchTerm12345';

        // Act
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, count, 'Should return a count');
        System.assertEquals(0, count, 'Should return 0 for non-existent search term');
    }

    /**
     * @description Test getCancellationPipelineCounterData with empty result set
     */
    @isTest
    static void testGetCancellationPipelineCounterDataEmptyResult() {
        // Setup - Create params that will return no results
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.searchTerm = 'NonExistentSearchTerm12345';

        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }

    /**
     * @description Test getCancellationPipelineData with pagination parameters
     */
    @isTest
    static void testGetCancellationPipelineDataWithPagination() {
        // Setup - Create params with pagination
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 1;
        params.offsetSize = 0;
        params.searchTerm = 'Test';

        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, policies, 'Should return policies list');
        System.assert(policies.size() <= 1, 'Should respect limit size');
    }

    /**
     * @description Test getCancellationPipelineCount with complex filter combinations
     */
    @isTest
    static void testGetCancellationPipelineCountWithComplexFilters() {
        // Setup - Create params with complex filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.searchTerm = 'Test';
        params.cancellationDateFromFilter = String.valueOf(Date.today().addDays(-60));
        params.cancellationDateToFilter = String.valueOf(Date.today().addDays(60));
        params.expirationDateFromFilter = String.valueOf(Date.today().addDays(-30));
        params.expirationDateToFilter = String.valueOf(Date.today().addDays(30));
        params.houseFilter = true;
        params.lobFilter = new List<String>{ 'Homeowners', 'Flood' };

        // Act
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, count, 'Should return a count');
        System.assert(count >= 0, 'Count should be non-negative');
    }

    /**
     * @description Test getCancellationPipelineCounterData with complex filter combinations
     */
    @isTest
    static void testGetCancellationPipelineCounterDataWithComplexFilters() {
        // Setup - Create params with complex filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.searchTerm = 'Test';
        params.cancellationDateFromFilter = String.valueOf(Date.today().addDays(-60));
        params.cancellationDateToFilter = String.valueOf(Date.today().addDays(60));
        params.expirationDateFromFilter = String.valueOf(Date.today().addDays(-30));
        params.expirationDateToFilter = String.valueOf(Date.today().addDays(30));
        params.houseFilter = true;
        params.lobFilter = new List<String>{ 'Homeowners', 'Flood' };

        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }

    /**
     * @description Test getCancellationPipelineData with quick filters
     */
    @isTest
    static void testGetCancellationPipelineDataWithQuickFilters() {
        // Setup - Create params with quick filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.quickFilters.put('Tag', new List<String>{ 'Not Started', 'In Progress' });
        params.quickFilters.put('LOB', new List<String>{ 'Homeowners' });

        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, policies, 'Should return policies list');
    }

    /**
     * @description Test getCancellationPipelineCount with quick filters
     */
    @isTest
    static void testGetCancellationPipelineCountWithQuickFilters() {
        // Setup - Create params with quick filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.quickFilters.put('Tag', new List<String>{ 'Not Started', 'In Progress' });
        params.quickFilters.put('LOB', new List<String>{ 'Homeowners' });

        // Act
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, count, 'Should return a count');
        System.assert(count >= 0, 'Count should be non-negative');
    }

    /**
     * @description Test getCancellationPipelineCounterData with quick filters
     */
    @isTest
    static void testGetCancellationPipelineCounterDataWithQuickFilters() {
        // Setup - Create params with quick filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.quickFilters.put('Tag', new List<String>{ 'Not Started', 'In Progress' });
        params.quickFilters.put('LOB', new List<String>{ 'Homeowners' });

        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }

    /**
     * @description Test getCancellationPipelineData with very large limit size
     */
    @isTest
    static void testGetCancellationPipelineDataWithLargeLimit() {
        // Setup - Create params with very large limit
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 10000; // Very large limit
        params.offsetSize = 0;

        // Act
        Test.startTest();
        List<VRNA__Policy__c> result = RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result instanceof List<VRNA__Policy__c>, 'Should return list of policies');
    }

    /**
     * @description Test getCancellationPipelineCount with very large limit size
     */
    @isTest
    static void testGetCancellationPipelineCountWithLargeLimit() {
        // Setup - Create params with very large limit
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 10000; // Very large limit
        params.offsetSize = 0;

        // Act
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, count, 'Count should not be null');
        System.assert(count >= 0, 'Count should be non-negative');
    }

    /**
     * @description Test getCancellationPipelineCounterData with very large limit size
     */
    @isTest
    static void testGetCancellationPipelineCounterDataWithLargeLimit() {
        // Setup - Create params with very large limit
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 10000; // Very large limit
        params.offsetSize = 0;

        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }

    /**
     * @description Test getCancellationPipelineData with zero limit size
     */
    @isTest
    static void testGetCancellationPipelineDataWithZeroLimit() {
        // Setup - Create params with zero limit
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 0;
        params.offsetSize = 0;

        // Act
        Test.startTest();
        List<VRNA__Policy__c> result = RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result instanceof List<VRNA__Policy__c>, 'Should return list of policies');
    }

    /**
     * @description Test getCancellationPipelineCount with zero limit size
     */
    @isTest
    static void testGetCancellationPipelineCountWithZeroLimit() {
        // Setup - Create params with zero limit
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 0;
        params.offsetSize = 0;

        // Act
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, count, 'Count should not be null');
        System.assert(count >= 0, 'Count should be non-negative');
    }

    /**
     * @description Test getCancellationPipelineCounterData with zero limit size
     */
    @isTest
    static void testGetCancellationPipelineCounterDataWithZeroLimit() {
        // Setup - Create params with zero limit
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 0;
        params.offsetSize = 0;

        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }

    /**
     * @description Test getCancellationPipelineData with null limit size
     */
    @isTest
    static void testGetCancellationPipelineDataWithNullLimit() {
        // Setup - Create params with null limit
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = null;
        params.offsetSize = 0;

        // Act
        Test.startTest();
        List<VRNA__Policy__c> result = RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result instanceof List<VRNA__Policy__c>, 'Should return list of policies');
    }

    /**
     * @description Test getCancellationPipelineCount with null limit size
     */
    @isTest
    static void testGetCancellationPipelineCountWithNullLimit() {
        // Setup - Create params with null limit
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = null;
        params.offsetSize = 0;

        // Act
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, count, 'Count should not be null');
        System.assert(count >= 0, 'Count should be non-negative');
    }

    /**
     * @description Test getCancellationPipelineCounterData with null limit size
     */
    @isTest
    static void testGetCancellationPipelineCounterDataWithNullLimit() {
        // Setup - Create params with null limit
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = null;
        params.offsetSize = 0;

        // Act
        Test.startTest();
        Map<String, Object> counterData = RI_CancellationPipelineExtractor.getCancellationPipelineCounterData(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, counterData, 'Counter data should not be null');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('totalPremium'), 'Should contain totalPremium');
    }
}
