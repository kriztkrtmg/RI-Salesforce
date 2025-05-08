/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-08-2025
 * @last modified by  : Sumee
**/
@isTest
private class RI_RenewalPipelineUtils_TEST {
    static final Id POLICY_PERSONAL_WRITTEN_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
		.get('Written_PL')
		.getRecordTypeId();
     @testSetup
    static void setupTestData() {
        
        Map<String, Id> profileMap = new Map<String, Id>();
		for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
			profileMap.put(p.Name, p.Id);
		}
        
        // Create Ledger setup to match the Agency name
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;
        
        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;
        
        // Create Ledger record with the same name as the Agency used on policies
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
        insert ledger;
        
        User accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
		accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
		accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
		accountManagerUser.Id = null;
		accountManagerUser.VRNA__Account_Manager__c = true;
        
        insert accountManagerUser;
        
        // Create users
		User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
		producerUser.Username = 'producerUser@renegadeinsurance.com';
		producerUser.Email = 'producerUser@renegadeinsurance.com';
		producerUser.Id = null;

        insert producerUser;
        
        // Create Carrier Account
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
        insert carrierAccount;
        
        // Create test Account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('TestAccount One');
        testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
        testAccount.Branch__c = 'Platform';
        insert testAccount;
        // Get Record Types
        Id writtenPL = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;

        // Create Policy with status Pre-Qualification but DON'T insert yet
        VRNA__Policy__c preQualPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        preQualPolicy.VRNA__Primary_Producer__c = producerUser.Id;
        preQualPolicy.VRNA__Account_Manager__c = accountManagerUser.Id;
        preQualPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
        preQualPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        preQualPolicy.VRNA__Branch__c = 'Platform';

        insert preQualPolicy;

        // Create a Proposed Carrier with Status = 'Won'
        Proposed_Carrier__c carrier = RI_TestUtility.createProposedCarrier(testAccount.Id, preQualPolicy.Id);
        carrier.Carrier_Name__c = carrierAccount.Id;
        carrier.Status__c = 'Won';

        // Insert Policy now, and update the Proposed Carrier to link to this Policy
        carrier.Policy__c = preQualPolicy.Id;
        insert carrier;
        

            // Assign RecordTypeId before inserting — assume writtenPL is already defined
                preQualPolicy.RecordTypeId = writtenPL;
                preQualPolicy.VRNA__Policy_Type__c = 'Homeowners';
                preQualPolicy.VRNA__Expiration_Date__c = System.today().addDays(10);
                preQualPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
                preQualPolicy.VRNA__Department__c = 'Personal';
                preQualPolicy.Date_Bound__c = System.today().addDays(15);
                preQualPolicy.VRNA__Effective_Date__c = System.today();
                preQualPolicy.Approval_Status__c = 'Approved';
                preQualPolicy.VRNA__Branch__c = 'Main';
                preQualPolicy.VRNA__Account_Manager__c = accountManagerUser.Id; // use current user
                preQualPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
                preQualPolicy.VRNA__Agency_Code__c = 'XYZ123';
                preQualPolicy.VRNA__Policy_Number__c = 'P00001';
                preQualPolicy.VRNA__Billing_Company__c = carrierAccount.Id;
                preQualPolicy.VRNA__Billing_Type__c = 'Agency Bill';
                preQualPolicy.Payment_Type__c = 'ACH / EFT';
                preQualPolicy.VRNA__Address_1__c = '123 Main St';
                preQualPolicy.VRNA__City__c = 'Atlanta';
                preQualPolicy.VRNA__Postal_Code__c = '30301';
                preQualPolicy.VRNA__State_txt__c = 'GA';
                preQualPolicy.VRNA__Initial_Premium_Amount__c = 1000;
                preQualPolicy.RecordTypeId = POLICY_PERSONAL_WRITTEN_ID;
                preQualPolicy.VRNA__Status__c = 'New';
            
                update preQualPolicy;
    }
    
    @isTest
    static void testGetFilteredValues() {
        // Setup
        String[] inputValues = new String[]{'Critical', 'Invalid Tag'};
        List<String> validValues = new List<String>{'Critical', 'High Risk', 'Post Expiry'};
        
        // Act
        Test.startTest();
        Set<String> result = RI_RenewalPipelineUtils.getFilteredValues(inputValues, validValues);
        Test.stopTest();
        
        // Assert
        System.assertEquals(1, result.size(), 'Should only return valid tag');
        System.assert(result.contains('Critical'), 'Should contain valid tag');
    }
    
    @isTest
    static void testIsFiltered() {
        // Setup
        String[] emptyFilter = new String[]{};
        String[] nullFilter = null;
        String[] validFilter = new String[]{'Critical'};
        
        // Act & Assert
        Test.startTest();
        System.assertEquals(false, RI_RenewalPipelineUtils.isFiltered(emptyFilter), 'Empty filter should return false');
        System.assertEquals(false, RI_RenewalPipelineUtils.isFiltered(nullFilter), 'Null filter should return false');
        System.assertEquals(true, RI_RenewalPipelineUtils.isFiltered(validFilter), 'Valid filter should return true');
        Test.stopTest();
    }

    @isTest
    static void testOrderPoliciesByTag() {
        // Get policies from setup data
        RI_RenewalPipelineExtractorDto params = new RI_RenewalPipelineExtractorDto();
        params.limitSize = 10;
        params.offsetSize = 0;

        // Call the service to get policies from setup data
        List<VRNA__Policy__c> queriedPolicies = RI_RenewalPipelineQueryService.queryRenewals(params);

        Test.startTest();
        List<VRNA__Policy__c> orderedPolicies = RI_RenewalPipelineUtils.orderPoliciesByTag(queriedPolicies);
        Test.stopTest();
        
        // Assert
        System.assertEquals(1, orderedPolicies.size(), 'Should return exactly one policy from setup data');
        
        // Check ordering: Critical
        Boolean foundExpiringSoon = false;        
        // Critical policies should come first
        if (orderedPolicies[0].Renewal_Tag__c == 'Expiring Soon') {
            foundExpiringSoon = true;
        }
        
        System.assert(foundExpiringSoon, 'Expiring Soon policies should be in the first positions');

    }
   

    @isTest
    static void testBuildSearchConditions() {
        // Setup
        String searchTerm = 'test@example.com';
        
        // Act
        Test.startTest();
        String result = RI_RenewalPipelineUtils.buildSearchConditions(searchTerm);
        Test.stopTest();
        // Assert
        System.assert(result.contains('VRNA__Account__r.VRNA__Email__c LIKE \'%test@example.com%\''), 'Should contain email search');
    }
    @isTest
    static void testBuildLOBFilter() {
        // Setup
        Set<String> filteredLobs = new Set<String>{'Personal', 'Commercial'};
        
        // Act
        Test.startTest();
        String result = RI_RenewalPipelineUtils.buildLOBFilter(filteredLobs);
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
        String result = RI_RenewalPipelineUtils.buildPremiumFilterConditions(minPremium, maxPremium);
        Test.stopTest();
        
        // Assert
        System.assert(result.contains('VRNA__Initial_Premium_Amount__c >= 1000'), 'Should contain min premium condition');
        System.assert(result.contains('VRNA__Initial_Premium_Amount__c <= 5000'), 'Should contain max premium condition');
    }
    @isTest
    static void testBuildDateFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new RI_RenewalPipelineExtractorDto();
        Date today = Date.today();
        Date futureDate = today.addDays(30);
        params.expirationDateFromFilter = String.valueOf(today);
        params.expirationDateToFilter = String.valueOf(futureDate);
        
        // Act
        Test.startTest();
        String result = RI_RenewalPipelineUtils.buildDateRangeFilterConditions(params);
        Test.stopTest();
        
        // Assert - Date fields in SOQL should NOT have quotes
        System.assert(result.contains('VRNA__Expiration_Date__c >= ' + String.valueOf(today)), 'Should contain expiration date from condition without quotes');
        System.assert(result.contains('VRNA__Expiration_Date__c <= ' + String.valueOf(futureDate)), 'Should contain expiration date to condition without quotes');
    }
    @isTest
    static void testBuildEffectiveDateFilterConditions() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new RI_RenewalPipelineExtractorDto();
        Date today = Date.today();
        Date pastDate = today.addDays(-30);
        
        params.effectiveDateFromFilter = String.valueOf(pastDate);
        params.effectiveDateToFilter = String.valueOf(today);
        
        // Act
        Test.startTest();
        String result = RI_RenewalPipelineUtils.buildDateRangeFilterConditions(params);
        Test.stopTest();
        
        // Assert
        System.assert(result.contains('VRNA__Effective_Date__c >= ' + String.valueOf(pastDate)), 
                     'Should contain effective date from condition without quotes');
        System.assert(result.contains('VRNA__Effective_Date__c <= ' + String.valueOf(today)), 
                     'Should contain effective date to condition without quotes');
    }
     @isTest
    static void testFilterByDepartment() {
        // Setup
        Set<String> filteredLobs = new Set<String>{'Personal', 'Commercial'};
        
        // Act
        Test.startTest();
        String result = RI_RenewalPipelineUtils.buildLOBFilter(filteredLobs);
        Test.stopTest();
        
        // Assert
        System.assertEquals(
            ' AND VRNA__Department__c IN (\'Personal\',\'Commercial\')',
            result,
            'Should return correct LOB filter condition'
        );
    }
}