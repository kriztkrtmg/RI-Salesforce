/**
 * @description       : Test class for Policy Pipeline Utils
 * @author            : Sankalpa KC
 * @group             : Policy Pipeline
 * @last modified on  : 06-02-2025
 * @last modified by  : Sankalpa KC
**/
@isTest
private class RI_PolicyPipelineUtils_TEST {

    /**
     * @description Setup test data
     */
     @testSetup
    static void setupTestData() {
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
		policies[0].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[0].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
        policies[0].VRNA__Department__c = 'Personal'; // Add Department field for LOB filtering

        policies[1].VRNA__Policy_Type__c = 'Flood';
        policies[1].RecordTypeId = prospectiveCL;
        policies[1].VRNA__House__c = true;
		policies[1].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[1].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
        policies[1].VRNA__Department__c = 'Commercial'; // Add Department field for LOB filtering


        // Cross-sell for PL & CL
        policies[2].VRNA__Policy_Type__c = 'Homeowners';
        policies[2].Cross_Sell__c = true;
        policies[2].RecordTypeId = prospectivePL;
        policies[2].VRNA__House__c = true;
		policies[2].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[2].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
        policies[2].VRNA__Department__c = 'Personal'; // Add Department field for LOB filtering



        policies[3].VRNA__Policy_Type__c = 'Flood';
        policies[3].Cross_Sell__c = true;
        policies[3].RecordTypeId = prospectiveCL;
        policies[3].VRNA__House__c = true;
		policies[3].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[3].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
        policies[3].VRNA__Department__c = 'Commercial'; // Add Department field for LOB filtering


        // Win-back for PL & CL
        policies[4].VRNA__Policy_Type__c = 'Homeowners';
        policies[4].VRNA__Next_X_Date__c = System.today().addDays(5);
        policies[4].RecordTypeId = prospectivePL;
        policies[4].VRNA__House__c = true;
		policies[4].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[4].Lost_Reason__c = 'Failed Inspection';
        policies[4].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
        policies[4].VRNA__Department__c = 'Personal'; // Add Department field for LOB filtering



        policies[5].VRNA__Policy_Type__c = 'Flood';
        policies[5].VRNA__Next_X_Date__c = System.today().addDays(5);
        policies[5].RecordTypeId = prospectiveCL;
        policies[5].VRNA__House__c = true;
		policies[5].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[5].Lost_Reason__c = 'Failed Inspection';
        policies[5].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
        policies[5].VRNA__Department__c = 'Commercial'; // Add Department field for LOB filtering



        insert policies;
    }
    
    /**
     * @description Test method for getting filtered values
     */
    @isTest
    static void testGetFilteredValues() {
        // Setup
        String[] inputValues = new String[]{'Fresh', 'Invalid Tag'};
        List<String> validValues = new List<String>{'Fresh', 'Cross-sell', 'Follow-up', 'Win-back', 'Late'};
        
        // Act
        Test.startTest();
        Set<String> result = RI_PolicyPipelineUtils.getFilteredValues(inputValues, validValues);
        Test.stopTest();
        
        // Assert
        System.assertEquals(1, result.size(), 'Should only return valid tag');
        System.assert(result.contains('Fresh'), 'Should contain valid tag');
    }
    
    /**
     * @description Test method for checking if a filter is applied
     */
    @isTest
    static void testIsFiltered() {
        // Setup
        String[] emptyFilter = new String[]{};
        String[] nullFilter = null;
        String[] validFilter = new String[]{'Fresh'};
        
        // Act & Assert
        Test.startTest();
        System.assertEquals(false, RI_PolicyPipelineUtils.isFiltered(emptyFilter), 'Empty filter should return false');
        System.assertEquals(false, RI_PolicyPipelineUtils.isFiltered(nullFilter), 'Null filter should return false');
        System.assertEquals(true, RI_PolicyPipelineUtils.isFiltered(validFilter), 'Valid filter should return true');
        Test.stopTest();
    }

    /**
     * @description Test method for ordering policies by tag
     */
    @isTest
    static void testOrderPoliciesByTag() {
        // Get policies from setup data
        RI_PolicyPipelineExtractorDto params = new RI_PolicyPipelineExtractorDto();
        params.limitSize = 10;
        params.offsetSize = 0;

        // Call the service to get policies from setup data
        List<VRNA__Policy__c> queriedPolicies = RI_PolicyPipelineQueryService.queryPolicies(params);

        Test.startTest();
        List<VRNA__Policy__c> orderedPolicies = RI_PolicyPipelineUtils.orderPoliciesByTag(queriedPolicies);
        Test.stopTest();
        
        // Assert
        System.assert(orderedPolicies.size() >= 6, 'Should return at least 6 policies from setup data');
        
        // Check ordering: Fresh -> Cross-sell -> Win-back
        Boolean foundFresh = false;
        Boolean foundCrossSell = false;
        Boolean foundWinBack = false;
        
        // Fresh policies should come first
        for (Integer i = 0; i < orderedPolicies.size(); i++) {
            if (i < 2 && orderedPolicies[i].Tag__c == 'Fresh') {
                foundFresh = true;
            }
            
            if (i >= 2 && i < 4 && orderedPolicies[i].Tag__c == 'Cross-sell') {
                foundCrossSell = true;
            }
            
            if (i >= 4 && i < 6 && orderedPolicies[i].Tag__c == 'Win-back') {
                foundWinBack = true;
            }
        }
        
        System.assert(foundFresh, 'Fresh policies should be in the first positions');
        System.assert(foundCrossSell, 'Cross-sell policies should be in the middle positions');
        System.assert(foundWinBack, 'Win-back policies should be in the last positions');
    }

    /**
     * @description Test method for building search conditions
     */
    @isTest
    static void testBuildSearchConditions() {
        // Setup
        String searchTerm = 'test@example.com';
        
        // Act
        Test.startTest();
        String result = RI_PolicyPipelineUtils.buildSearchConditions(searchTerm);
        Test.stopTest();
        
        // Assert
        System.assert(result.contains('VRNA__Account__r.VRNA__Email__c LIKE \'%test@example.com%\''), 'Should contain email search');
    }

    /**
     * @description Test method for building LOB filter conditions
     */
    @isTest
    static void testBuildLobFilterConditions() {
        // Setup
        Set<String> filteredLobs = new Set<String>{'Personal', 'Commercial'};
        
        // Act
        Test.startTest();
        String result = RI_PolicyPipelineUtils.buildLobFilterConditions(filteredLobs);
        Test.stopTest();
        
        // Assert
        System.assertEquals(
            ' AND VRNA__Department__c IN (\'Personal\',\'Commercial\')',
            result,
            'Should return correct LOB filter condition'
        );
    }

    /**
     * @description Test method for building premium filter conditions
     */
    @isTest
    static void testBuildPremiumFilterConditions() {
        // Setup
        String minPremium = '1000';
        String maxPremium = '5000';
        
        // Act
        Test.startTest();
        String result = RI_PolicyPipelineUtils.buildPremiumFilterConditions(minPremium, maxPremium);
        Test.stopTest();
        
        // Assert
        System.assert(result.contains('VRNA__Initial_Premium_Amount__c >= 1000'), 'Should contain min premium condition');
        System.assert(result.contains('VRNA__Initial_Premium_Amount__c <= 5000'), 'Should contain max premium condition');
    }

    /**
     * @description Test method for building date filter conditions
     */
    @isTest
    static void testBuildDateFilterConditions() {
        // Setup
        RI_PolicyPipelineExtractorDto params = new RI_PolicyPipelineExtractorDto();
        Date today = Date.today();
        Date futureDate = today.addDays(30);
        params.expirationDateFromFilter = String.valueOf(today);
        params.expirationDateToFilter = String.valueOf(futureDate);
        
        // Act
        Test.startTest();
        String result = RI_PolicyPipelineUtils.buildDateFilterConditions(params);
        Test.stopTest();
        
        // Assert - Date fields in SOQL should NOT have quotes
        System.assert(result.contains('VRNA__Expiration_Date__c >= ' + String.valueOf(today)), 'Should contain expiration date from condition without quotes');
        System.assert(result.contains('VRNA__Expiration_Date__c <= ' + String.valueOf(futureDate)), 'Should contain expiration date to condition without quotes');
    }

    /**
     * @description Test method for building effective date filter conditions
     */
    @isTest
    static void testBuildEffectiveDateFilterConditions() {
        // Setup
        RI_PolicyPipelineExtractorDto params = new RI_PolicyPipelineExtractorDto();
        Date today = Date.today();
        Date pastDate = today.addDays(-30);
        
        params.effectiveDateFromFilter = String.valueOf(pastDate);
        params.effectiveDateToFilter = String.valueOf(today);
        
        // Act
        Test.startTest();
        String result = RI_PolicyPipelineUtils.buildDateFilterConditions(params);
        Test.stopTest();
        
        // Assert
        System.assert(result.contains('VRNA__Effective_Date__c >= ' + String.valueOf(pastDate)), 
                     'Should contain effective date from condition without quotes');
        System.assert(result.contains('VRNA__Effective_Date__c <= ' + String.valueOf(today)), 
                     'Should contain effective date to condition without quotes');
    }

    /**
     * @description Test method for searching policies by account ID
     */
    @isTest
    static void testSearchByAccountId() {
        // Get account from setup data
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'TestAccount One' LIMIT 1];
        
        // Create parameters with account ID as search term
        RI_PolicyPipelineExtractorDto params = new RI_PolicyPipelineExtractorDto();
        params.limitSize = 10;
        params.offsetSize = 0;
        params.searchTerm = testAccount.Id;
        
        // Act
        Test.startTest();
        List<VRNA__Policy__c> searchResults = RI_PolicyPipelineQueryService.queryPolicies(params);
        Test.stopTest();
        
        // Assert   
        System.assertEquals(6, searchResults.size(), 'Should return all 6 policies linked to this account from setup data');
        
        // Verify all retrieved policies belong to our test account
        for (VRNA__Policy__c policy : searchResults) {
            System.assertEquals(testAccount.Id, policy.VRNA__Account__c, 'Policy should belong to the searched account');
        }
    }

    /**
     * @description Test method for filtering policies by department
     */
     @isTest
    static void testFilterByDepartment() {
        // Setup
        Set<String> filteredLobs = new Set<String>{'Personal', 'Commercial'};
        
        // Act
        Test.startTest();
        String result = RI_PolicyPipelineUtils.buildLobFilterConditions(filteredLobs);
        Test.stopTest();
        
        // Assert
        System.assertEquals(
            ' AND VRNA__Department__c IN (\'Personal\',\'Commercial\')',
            result,
            'Should return correct LOB filter condition'
        );
    }

    /**
     * @description Test method for filtering policies by tag type
     */
    @isTest
    static void testFilterByTagType() {
        // Create DTOs with different tag filters
        RI_PolicyPipelineExtractorDto freshParams = new RI_PolicyPipelineExtractorDto();
        freshParams.limitSize = 10;
        freshParams.offsetSize = 0;
        freshParams.tagFilter = new String[]{'Fresh'};
        
        RI_PolicyPipelineExtractorDto crossSellParams = new RI_PolicyPipelineExtractorDto();
        crossSellParams.limitSize = 10;
        crossSellParams.offsetSize = 0;
        crossSellParams.tagFilter = new String[]{'Cross-sell'};
        
        RI_PolicyPipelineExtractorDto winBackParams = new RI_PolicyPipelineExtractorDto();
        winBackParams.limitSize = 10;
        winBackParams.offsetSize = 0;
        winBackParams.tagFilter = new String[]{'Win-back'};
        
        // Act
        Test.startTest();
        List<VRNA__Policy__c> freshPolicies = RI_PolicyPipelineQueryService.queryPolicies(freshParams);
        List<VRNA__Policy__c> crossSellPolicies = RI_PolicyPipelineQueryService.queryPolicies(crossSellParams);
        List<VRNA__Policy__c> winBackPolicies = RI_PolicyPipelineQueryService.queryPolicies(winBackParams);
        Test.stopTest();
        
        // Assert
        System.assertEquals(2, freshPolicies.size(), 'Should return 2 Fresh policies');
        System.assertEquals(2, crossSellPolicies.size(), 'Should return 2 Cross-sell policies');
        System.assertEquals(2, winBackPolicies.size(), 'Should return 2 Win-back policies');
        
        // Verify tag for each policy
        for (VRNA__Policy__c policy : freshPolicies) {
            System.assertEquals('Fresh', policy.Tag__c, 'Policy should have Fresh tag');
        }
        
        for (VRNA__Policy__c policy : crossSellPolicies) {
            System.assertEquals('Cross-sell', policy.Tag__c, 'Policy should have Cross-sell tag');
        }
        
        for (VRNA__Policy__c policy : winBackPolicies) {
            System.assertEquals('Win-back', policy.Tag__c, 'Policy should have Win-back tag');
        }
    }
    
    /**
     * @description Test method for querying policies with added date filters
     */
    @isTest
    static void testQueryWithAddedDateFilters() {
        // Setup parameters with today's date for added date filter
        RI_PolicyPipelineExtractorDto params = new RI_PolicyPipelineExtractorDto();
        params.limitSize = 10;
        params.offsetSize = 0;
        params.addedDateFromFilter = String.valueOf(Date.today());
        params.addedDateToFilter = String.valueOf(Date.today());
        
        // Act
        Test.startTest();
        String result = RI_PolicyPipelineUtils.buildDateFilterConditions(params);
        Test.stopTest();
        
        // Assert
        String expectedFromCondition = ' AND CreatedDate >= ' + String.valueOf(Date.today()) + 'T00:00:00Z';
        String expectedToCondition = ' AND CreatedDate <= ' + String.valueOf(Date.today()) + 'T23:59:59Z';
        System.assert(result.contains(expectedFromCondition), 'Should contain the correct from date condition');
        System.assert(result.contains(expectedToCondition), 'Should contain the correct to date condition');
    }

}