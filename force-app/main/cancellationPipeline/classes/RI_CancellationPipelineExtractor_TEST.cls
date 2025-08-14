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

        // Lost policy
        policies[2].VRNA__Policy_Type__c = 'Homeowners';
        policies[2].RecordTypeId = writtenPL;
        policies[2].VRNA__Status__c = 'Not Written (Not Sold)';
        policies[2].VRNA__Cancellation_Date__c = Date.today().addDays(-15);
        policies[2].VRNA__Initial_Premium_Amount__c = 3000;
        policies[2].VRNA__Expiration_Date__c = Date.today().addDays(90);
        policies[2].VRNA__Department__c = 'Personal';
        policies[2].Ever_Cancelled__c = true;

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
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(invalidParams);
        Test.stopTest();

        // Should return empty list or default values instead of throwing exception
        System.assertNotEquals(null, policies, 'Should return a list (even if empty)');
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
        System.assert(counterData.containsKey('savedPercentage'), 'Should contain savedPercentage');
        System.assert(counterData.containsKey('savedPolicyCount'), 'Should contain savedPolicyCount');
        System.assert(counterData.containsKey('savedPremiumTotal'), 'Should contain savedPremiumTotal');
        System.assert(
            counterData.containsKey('pendingCancellationPolicyCount'),
            'Should contain pendingCancellationPolicyCount'
        );
        System.assert(counterData.containsKey('lostPolicyCount'), 'Should contain lostPolicyCount');
        System.assert(counterData.containsKey('lostPremiumTotal'), 'Should contain lostPremiumTotal');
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
        System.assert(counterData.containsKey('savedPercentage'), 'Should contain savedPercentage');
        System.assert(counterData.containsKey('savedPolicyCount'), 'Should contain savedPolicyCount');
    }
}
