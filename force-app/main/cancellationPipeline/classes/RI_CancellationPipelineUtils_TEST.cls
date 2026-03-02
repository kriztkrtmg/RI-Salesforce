/**
 * @description       : Test class for Cancellation Pipeline Utils
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 09-17-2025
 * @last modified by  : Ranjan Koirala
 **/
@isTest
private class RI_CancellationPipelineUtils_TEST {
    @isTest
    static void testGetFilteredValues() {
        // Test with valid and invalid tag values
        String[] inputValues = new List<String>{ 'Not Started', 'Invalid Tag' };
        List<String> validValues = new List<String>{ 'Not Started', 'In Progress', 'Saved' };

        // Execute
        Set<String> result = RI_CancellationPipelineUtils.getFilteredValues(inputValues, validValues);

        // Verify
        System.assertEquals(1, result.size(), 'Should return only valid values');
        System.assert(result.contains('Not Started'), 'Should contain valid tag');
    }

    @isTest
    static void testGetFilteredValuesWithNullInput() {
        // Test with null input
        List<String> validValues = new List<String>{ 'Not Started', 'In Progress', 'Saved' };

        // Execute
        Set<String> result = RI_CancellationPipelineUtils.getFilteredValues(null, validValues);

        // Verify - should return all valid values when input is null
        System.assertEquals(validValues.size(), result.size(), 'Should return all valid values when input is null');
    }

    @isTest
    static void testGetFilteredValuesWithValidFilter() {
        // Test with valid filter
        String[] validFilter = new List<String>{ 'Not Started' };
        List<String> validValues = new List<String>{ 'Not Started', 'In Progress', 'Saved' };

        // Execute
        Set<String> result = RI_CancellationPipelineUtils.getFilteredValues(validFilter, validValues);

        // Verify
        System.assertEquals(1, result.size(), 'Should return only the valid filter value');
        System.assert(result.contains('Not Started'), 'Should contain the valid filter value');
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
            // Not Started - Cancellation Task Status = "Not Started"
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            // In Progress - Cancellation Task Status = "In Progress"
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            // Lost - Policy status = "Not Written (Not Sold)"
            RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false)
        };

        // Update policy fields to match tag criteria
        policies[0].RecordTypeId = writtenPL;
        policies[0].VRNA__Policy_Type__c = 'Homeowners';
        policies[0].Cancellation_Task_Status__c = 'Not Started';
        policies[0].VRNA__Cancellation_Date__c = Date.today().addDays(15);
        policies[0].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[0].VRNA__Effective_Date__c = System.today();
        policies[0].Ever_Cancelled__c = true;
        policies[0].Latest_PCH_Type__c = null;
        policies[0].CCV_Policy__c = false;
        policies[0].VRNA__Package_Type__c = 'Monoline';

        policies[1].RecordTypeId = writtenPL;
        policies[1].VRNA__Policy_Type__c = 'Flood';
        policies[1].Cancellation_Task_Status__c = 'In Progress';
        policies[1].VRNA__Cancellation_Date__c = Date.today().addDays(15);
        policies[1].VRNA__Expiration_Date__c = System.today();
        policies[1].VRNA__Effective_Date__c = System.today().addDays(-10);
        policies[1].Ever_Cancelled__c = true;
        policies[1].Latest_PCH_Type__c = null;
        policies[1].CCV_Policy__c = false;
        policies[1].VRNA__Package_Type__c = 'Monoline';

        policies[2].RecordTypeId = writtenPL;
        policies[2].VRNA__Policy_Type__c = 'Homeowners';
        policies[2].VRNA__Status__c = 'Pending Cancellation'; // Use valid status
        policies[2].VRNA__Cancellation_Date__c = Date.today().addDays(-16); // More than 15 days ago = "Lost" tag
        policies[2].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[2].VRNA__Effective_Date__c = System.today();
        policies[2].Ever_Cancelled__c = true;
        policies[2].CCV_Policy__c = false;
        policies[2].VRNA__Package_Type__c = 'Monoline';
        policies[2].Cancellation_Task_Status__c = null; // Not "In Progress" so it will be "Lost"

        insert policies;

        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 10;
        params.offsetSize = 0;

        // Call the service to get policies
        List<VRNA__Policy__c> queriedPolicies = RI_CancellationPipelineQueryService.queryPolicies(params);

        Test.startTest();
        List<VRNA__Policy__c> orderedPolicies = RI_CancellationPipelineUtils.orderPoliciesByTag(queriedPolicies);
        Test.stopTest();

        // Assert
        System.assertEquals(3, orderedPolicies.size(), 'Should return all policies');
        System.assertEquals(
            'Not Started',
            orderedPolicies[0].Cancellation_Tag__c,
            'First policy should be Not Started'
        );
        System.assertEquals(
            'In Progress',
            orderedPolicies[1].Cancellation_Tag__c,
            'Second policy should be In Progress'
        );
        System.assertEquals('Lost', orderedPolicies[2].Cancellation_Tag__c, 'Third policy should be Lost');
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

    // @isTest
    // static void testBuildAdditionalDateFilterConditions() {
    // 	// Setup
    // 	RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
    // 	Date today = Date.today();
    // 	Date futureDate = today.addDays(30);
    // 	params.expirationDateFromFilter = String.valueOf(today);
    // 	params.expirationDateToFilter = String.valueOf(futureDate);

    // 	// Act
    // 	Test.startTest();
    // 	String result = RI_CancellationPipelineUtils.buildAdditionalDateFilterConditions(params);
    // 	Test.stopTest();

    // 	// Assert - Date fields in SOQL should NOT have quotes
    // 	System.assert(
    // 		result.contains('VRNA__Expiration_Date__c >= ' + String.valueOf(today)),
    // 		'Should contain expiration date from condition without quotes'
    // 	);
    // 	System.assert(
    // 		result.contains('VRNA__Expiration_Date__c <= ' + String.valueOf(futureDate)),
    // 		'Should contain expiration date to condition without quotes'
    // 	);
    // }

    // @isTest
    // static void testBuildEffectiveDateFilterConditions() {
    // 	// Setup
    // 	RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
    // 	Date today = Date.today();
    // 	Date pastDate = today.addDays(-30);

    // 	params.effectiveDateFromFilter = String.valueOf(pastDate);
    // 	params.effectiveDateToFilter = String.valueOf(today);

    // 	// Act
    // 	Test.startTest();
    // 	String result = RI_CancellationPipelineUtils.buildAdditionalDateFilterConditions(params);
    // 	Test.stopTest();

    // 	// Assert
    // 	System.assert(
    // 		result.contains('VRNA__Effective_Date__c >= ' + String.valueOf(pastDate)),
    // 		'Should contain effective date from condition without quotes'
    // 	);
    // 	System.assert(
    // 		result.contains('VRNA__Effective_Date__c <= ' + String.valueOf(today)),
    // 		'Should contain effective date to condition without quotes'
    // 	);
    // }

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

        // Set required fields to match cancellation pipeline query conditions
        policies[0].RecordTypeId = writtenPL;
        policies[0].VRNA__Policy_Type__c = 'Homeowners';
        policies[0].VRNA__Status__c = 'Pending Cancellation';
        policies[0].Cancellation_Task_Status__c = 'Not Started'; // Use current formula field
        policies[0].VRNA__Cancellation_Date__c = Date.today().addDays(15);
        policies[0].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[0].VRNA__Effective_Date__c = System.today();
        policies[0].VRNA__Department__c = 'Personal';
        policies[0].Ever_Cancelled__c = true;
        policies[0].Latest_PCH_Type__c = null;
        policies[0].VRNA__Superseded_By__c = null;
        policies[0].CCV_Policy__c = false;
        policies[0].VRNA__Package_Type__c = 'Monoline';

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

    /**
     * @description Test buildDateFilterConditions with null date filters
     */
    @isTest
    static void testBuildDateFilterConditionsWithNullParams() {
        // Setup - Create DTO with null date filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.cancellationDateFromFilter = null;
        params.cancellationDateToFilter = null;

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildDateFilterConditions(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Should return a string');
        System.assert(result.contains('Cancellation_Tag__c'), 'Should contain default filter when no date filters');
    }

    /**
     * @description Test buildDateFilterConditions with empty date filters
     */
    @isTest
    static void testBuildDateFilterConditionsWithEmptyDateFilters() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.cancellationDateFromFilter = '';
        params.cancellationDateToFilter = '';
        params.expirationDateFromFilter = '';
        params.expirationDateToFilter = '';

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildDateFilterConditions(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Should return a string');
        System.assert(result.contains('Cancellation_Tag__c'), 'Should contain default condition');
    }

    /**
     * @description Test buildDateFilterConditions with only from date
     */
    @isTest
    static void testBuildDateFilterConditionsWithOnlyFromDate() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.cancellationDateFromFilter = String.valueOf(Date.today());
        params.cancellationDateToFilter = '';

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildDateFilterConditions(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Should return a string');
        System.assert(result.contains('VRNA__Cancellation_Date__c'), 'Should contain cancellation date condition');
    }

    /**
     * @description Test buildDateFilterConditions with only to date
     */
    @isTest
    static void testBuildDateFilterConditionsWithOnlyToDate() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.cancellationDateFromFilter = '';
        params.cancellationDateToFilter = String.valueOf(Date.today().addDays(30));

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildDateFilterConditions(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Should return a string');
        System.assert(result.contains('VRNA__Cancellation_Date__c'), 'Should contain cancellation date condition');
    }

    /**
     * @description Test buildDateFilterConditions with invalid date formats
     */
    @isTest
    static void testBuildDateFilterConditionsWithInvalidDates() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.cancellationDateFromFilter = 'invalid-date';
        params.cancellationDateToFilter = 'invalid-date';

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildDateFilterConditions(params);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Should return a string even with invalid dates');
    }

    /**
     * @description Test buildLobFilterConditions with empty set
     */
    @isTest
    static void testBuildLobFilterConditionsWithEmptySet() {
        // Setup
        Set<String> lobs = new Set<String>();

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildLobFilterConditions(lobs);
        Test.stopTest();

        // Assert
        System.assertEquals('', result, 'Should return empty string for empty set');
    }

    /**
     * @description Test buildLobFilterConditions with valid lobs
     */
    @isTest
    static void testBuildLobFilterConditionsWithValidLobs() {
        // Setup
        Set<String> lobs = new Set<String>{ 'Personal', 'Commercial' };

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildLobFilterConditions(lobs);
        Test.stopTest();

        // Assert
        System.assertNotEquals('', result, 'Should return non-empty string');
        System.assert(result.contains('VRNA__Department__c'), 'Should contain department field');
    }

    /**
     * @description Test buildPremiumFilterConditions with null inputs
     */
    @isTest
    static void testBuildPremiumFilterConditionsWithNullInputs() {
        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildPremiumFilterConditions(null, null);
        Test.stopTest();

        // Assert
        System.assertEquals('', result, 'Should return empty string for null inputs');
    }

    /**
     * @description Test buildPremiumFilterConditions with valid values
     */
    @isTest
    static void testBuildPremiumFilterConditionsWithValidValues() {
        // Setup
        String minPremium = '500';
        String maxPremium = '2500';

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildPremiumFilterConditions(minPremium, maxPremium);
        Test.stopTest();

        // Assert
        System.assertNotEquals('', result, 'Should return non-empty string');
        System.assert(result.contains('VRNA__Initial_Premium_Amount__c'), 'Should contain premium field');
    }

    /**
     * @description Test buildSearchConditions with null input
     */
    @isTest
    static void testBuildSearchConditionsWithNull() {
        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildSearchConditions(null);
        Test.stopTest();

        // Assert
        System.assertEquals('', result, 'Should return empty string for null input');
    }

    /**
     * @description Test buildSearchConditions with empty string
     */
    @isTest
    static void testBuildSearchConditionsWithEmptyString() {
        // Setup
        String searchTerm = '';

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildSearchConditions(searchTerm);
        Test.stopTest();

        // Assert
        System.assertEquals('', result, 'Should return empty string for empty input');
    }

    /**
     * @description Test buildSearchConditions with whitespace only
     */
    @isTest
    static void testBuildSearchConditionsWithWhitespace() {
        // Setup
        String searchTerm = '   ';

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildSearchConditions(searchTerm);
        Test.stopTest();

        // Assert
        System.assertEquals('', result, 'Should return empty string for whitespace input');
    }

    /**
     * @description Test buildSearchConditions with special characters
     */
    @isTest
    static void testBuildSearchConditionsWithSpecialCharacters() {
        // Setup
        String searchTerm = 'Test\'s Policy "Special"';

        // Act
        Test.startTest();
        String result = RI_CancellationPipelineUtils.buildSearchConditions(searchTerm);
        Test.stopTest();

        // Assert
        System.assertNotEquals('', result, 'Should return non-empty string');
        System.assert(result.contains('Name'), 'Should contain Name field');
        System.assert(result.contains('VRNA__Account__r.Name'), 'Should contain Account Name field');
    }

    /**
     * @description Test getFilteredValues with null input values
     */
    @isTest
    static void testGetFilteredValuesWithNullInputValues() {
        // Setup
        String[] inputValues = null;
        List<String> validValues = new List<String>{ 'Value1', 'Value2' };

        // Act
        Test.startTest();
        Set<String> result = RI_CancellationPipelineUtils.getFilteredValues(inputValues, validValues);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Should return a set');
        System.assertEquals(2, result.size(), 'Should return all valid values when input is null');
    }

    /**
     * @description Test getFilteredValues with valid input values
     */
    @isTest
    static void testGetFilteredValuesWithValidInputValues() {
        // Setup
        String[] inputValues = new List<String>{ 'Value1', 'Value2', 'Value3' };
        List<String> validValues = new List<String>{ 'Value1', 'Value2' };

        // Act
        Test.startTest();
        Set<String> result = RI_CancellationPipelineUtils.getFilteredValues(inputValues, validValues);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Should return a set');
        System.assertEquals(2, result.size(), 'Should return set with 2 values');
        System.assert(result.contains('Value1'), 'Should contain Value1');
        System.assert(result.contains('Value2'), 'Should contain Value2');
    }

    /**
     * @description Test isFiltered with null input
     */
    @isTest
    static void testIsFilteredWithNull() {
        // Act
        Test.startTest();
        Boolean result = RI_CancellationPipelineUtils.isFiltered(null);
        Test.stopTest();

        // Assert
        System.assertEquals(false, result, 'Should return false for null input');
    }

    /**
     * @description Test isFiltered with empty array
     */
    @isTest
    static void testIsFilteredWithEmptyList() {
        // Setup
        String[] values = new List<String>{};

        // Act
        Test.startTest();
        Boolean result = RI_CancellationPipelineUtils.isFiltered(values);
        Test.stopTest();

        // Assert
        System.assertEquals(false, result, 'Should return false for empty array');
    }

    /**
     * @description Test isFiltered with array containing empty strings
     */
    @isTest
    static void testIsFilteredWithEmptyStrings() {
        // Setup
        String[] values = new List<String>{ '', '   ', null };

        // Act
        Test.startTest();
        Boolean result = RI_CancellationPipelineUtils.isFiltered(values);
        Test.stopTest();

        // Assert
        System.assertEquals(true, result, 'Should return true for non-empty array even with empty strings');
    }

    /**
     * @description Test isFiltered with valid values
     */
    @isTest
    static void testIsFilteredWithValidValues() {
        // Setup
        List<String> values = new List<String>{ 'Value1', 'Value2' };

        // Act
        Test.startTest();
        Boolean result = RI_CancellationPipelineUtils.isFiltered(values);
        Test.stopTest();

        // Assert
        System.assertEquals(true, result, 'Should return true for valid values');
    }
}
