/**
 * @description       : Test class for Cancellation Pipeline Utils
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 05-15-2025
 * @last modified by  : Sankalpa KC
 **/
@isTest
private class RI_CancellationPipelineUtils_TEST {
    @isTest
    static void testGetFilteredValues() {
        // Setup
        String[] inputValues = new List<String>{ 'Notice Received', 'Invalid Tag' };
        List<String> validValues = new List<String>{ 'Notice Received', 'Engaging', 'Saved' };

        // Act
        Test.startTest();
        Set<String> result = RI_CancellationPipelineUtils.getFilteredValues(inputValues, validValues);
        Test.stopTest();

        // Assert
        System.assertEquals(1, result.size(), 'Should only return valid tag');
        System.assert(result.contains('Notice Received'), 'Should contain valid tag');
    }

    @isTest
    static void testIsFiltered() {
        // Setup
        String[] emptyFilter = new List<String>{};
        String[] nullFilter = null;
        String[] validFilter = new List<String>{ 'Notice Received' };

        // Act & Assert
        Test.startTest();
        System.assertEquals(
            false,
            RI_CancellationPipelineUtils.isFiltered(emptyFilter),
            'Empty filter should return false'
        );
        System.assertEquals(
            false,
            RI_CancellationPipelineUtils.isFiltered(nullFilter),
            'Null filter should return false'
        );
        System.assertEquals(
            true,
            RI_CancellationPipelineUtils.isFiltered(validFilter),
            'Valid filter should return true'
        );
        Test.stopTest();
    }

    @isTest
    static void testOrderPoliciesByTag() {
        // Setup - Create test Account

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        // Create Ledger record with the same name as the Agency used on policies
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
        insert ledger;

        Account testAccount = RI_TestUtility.createAccount('TestAccount One');
        testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
        testAccount.Branch__c = 'Platform';
        insert testAccount;

        Id writtenPL = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;

        // Create policies with different scenarios to match tag criteria
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            // Notice Received - Pending Cancellation without Connected call
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            // Engaging - Pending Cancellation with Connected call
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            // Cancelled - Recent cancellation within 30 days
            RI_TestUtility.createPolicy(testAccount.Id, 'Cancelled', false)
        };

        // Update policy fields to match tag criteria
        policies[0].RecordTypeId = writtenPL;
        policies[0].VRNA__Policy_Type__c = 'Homeowners';
        policies[0].Risk_Review_Call_Outcome_Logged__c = 'No Response';
        policies[0].VRNA__Cancellation_Date__c = Date.today().addDays(15); // Within last 30 days
        policies[0].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[0].VRNA__Effective_Date__c = System.today();

        policies[1].RecordTypeId = writtenPL;
        policies[1].VRNA__Policy_Type__c = 'Flood';
        policies[1].Risk_Review_Call_Outcome_Logged__c = 'Connected';
        policies[1].VRNA__Cancellation_Date__c = Date.today().addDays(15); // Within last 30 days
        policies[1].VRNA__Expiration_Date__c = System.today();
        policies[1].VRNA__Effective_Date__c = System.today().addDays(-10);

        policies[2].RecordTypeId = writtenPL;
        policies[2].VRNA__Policy_Type__c = 'Homeowners';
        policies[2].VRNA__Cancellation_Date__c = Date.today().addDays(-15); // Within last 30 days
        policies[2].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[2].VRNA__Effective_Date__c = System.today();

        insert policies;

        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 10;
        params.offsetSize = 0;

        // Call the service to get policies
        List<VRNA__Policy__c> queriedPolicies = RI_CancellationPipelineQueryService.queryPolicies(params);

        // Debug statements to check policy values after insert

        Test.startTest();
        List<VRNA__Policy__c> orderedPolicies = RI_CancellationPipelineUtils.orderPoliciesByTag(queriedPolicies);
        Test.stopTest();

        // Assert
        System.assertEquals(3, orderedPolicies.size(), 'Should return all policies');
        System.assertEquals(
            'Early Cancellation',
            orderedPolicies[0].Cancellation_Tag__c,
            'First policy should be Notice Received'
        );
        System.assertEquals(
            'Notice Received',
            orderedPolicies[1].Cancellation_Tag__c,
            'Second policy should be Notice Received'
        );
        System.assertEquals('Engaging', orderedPolicies[2].Cancellation_Tag__c, 'Third policy should be Engaging');
    }

    @isTest
    static void testBuildDateFilterConditions() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        Date today = Date.today();
        Date futureDate = today.addDays(30);
        params.cancellationDateFromFilter = String.valueOf(today);
        params.cancellationDateToFilter = String.valueOf(futureDate);

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildDateFilterConditions(params);
        Test.stopTest();

        // Assert - Date fields in SOQL should NOT have quotes
        System.assert(
            result.contains('VRNA__Cancellation_Date__c >= ' + String.valueOf(today)),
            'Should contain from date condition without quotes'
        );
        System.assert(
            result.contains('VRNA__Cancellation_Date__c <= ' + String.valueOf(futureDate)),
            'Should contain to date condition without quotes'
        );
    }

    @isTest
    static void testBuildSearchConditions() {
        // Setup
        String searchTerm = 'test@example.com';

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildSearchConditions(searchTerm);
        Test.stopTest();

        // Assert
        System.assert(
            result.contains('VRNA__Account__r.VRNA__Email__c LIKE \'%test@example.com%\''),
            'Should contain email search'
        );
    }

    @isTest
    static void testBuildLobFilterConditions() {
        // Setup
        Set<String> filteredLobs = new Set<String>{ 'Personal', 'Commercial' };

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildLobFilterConditions(filteredLobs);
        Test.stopTest();

        // Assert
        System.assertEquals(
            ' AND VRNA__Department__c IN (\'Personal\',\'Commercial\')',
            result,
            'Should return correct LOB filter condition'
        );
    }

    @isTest
    static void testBuildPremiumFilterConditions() {
        // Setup
        String minPremium = '1000';
        String maxPremium = '5000';

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildPremiumFilterConditions(minPremium, maxPremium);
        Test.stopTest();

        // Assert
        System.assert(
            result.contains('VRNA__Initial_Premium_Amount__c >= 1000'),
            'Should contain min premium condition'
        );
        System.assert(
            result.contains('VRNA__Initial_Premium_Amount__c <= 5000'),
            'Should contain max premium condition'
        );
    }

    @isTest
    static void testBuildAdditionalDateFilterConditions() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        Date today = Date.today();
        Date futureDate = today.addDays(30);
        params.expirationDateFromFilter = String.valueOf(today);
        params.expirationDateToFilter = String.valueOf(futureDate);

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildAdditionalDateFilterConditions(params);
        Test.stopTest();

        // Assert - Date fields in SOQL should NOT have quotes
        System.assert(
            result.contains('VRNA__Expiration_Date__c >= ' + String.valueOf(today)),
            'Should contain expiration date from condition without quotes'
        );
        System.assert(
            result.contains('VRNA__Expiration_Date__c <= ' + String.valueOf(futureDate)),
            'Should contain expiration date to condition without quotes'
        );
    }

    @isTest
    static void testBuildEffectiveDateFilterConditions() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        Date today = Date.today();
        Date pastDate = today.addDays(-30);

        params.effectiveDateFromFilter = String.valueOf(pastDate);
        params.effectiveDateToFilter = String.valueOf(today);

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildAdditionalDateFilterConditions(params);
        Test.stopTest();

        // Assert
        System.assert(
            result.contains('VRNA__Effective_Date__c >= ' + String.valueOf(pastDate)),
            'Should contain effective date from condition without quotes'
        );
        System.assert(
            result.contains('VRNA__Effective_Date__c <= ' + String.valueOf(today)),
            'Should contain effective date to condition without quotes'
        );
    }

    @isTest
    static void testSearchByAccountId() {
        // Setup - Create test Account

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        // Create Ledger record with the same name as the Agency used on policies
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
        insert ledger;

        Account testAccount = RI_TestUtility.createAccount('SearchAccount');
        testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
        testAccount.Branch__c = 'Platform';
        insert testAccount;

        Id writtenPL = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;

        // Create some policies for this account
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false)
        };

        // Set required fields
        policies[0].RecordTypeId = writtenPL;
        policies[0].VRNA__Policy_Type__c = 'Homeowners';
        policies[0].Risk_Review_Call_Outcome_Logged__c = 'No Response';
        policies[0].VRNA__Cancellation_Date__c = Date.today().addDays(15); // Within last 30 days
        policies[0].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[0].VRNA__Effective_Date__c = System.today();

        insert policies;

        // Create parameters with account ID as search term
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 10;
        params.offsetSize = 0;
        params.searchTerm = testAccount.Id;

        // Act
        Test.startTest();
        List<VRNA__Policy__c> searchResults = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();

        // Assert
        System.assertEquals(1, searchResults.size(), 'Should return the policy linked to this account');
        System.assertEquals(
            testAccount.Id,
            searchResults[0].VRNA__Account__c,
            'Policy should belong to the searched account'
        );
    }
}
