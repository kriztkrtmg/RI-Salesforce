/**
 * @description       : Test class for RI_RenewalPipelineQueryService
 * @author            : Sumee
 * @group             : Renewal Pipeline
 * @last modified on  : 05-22-2025
**/
@isTest
private class RI_RenewalPipelineQueryService_TEST {

    static final Id POLICY_PERSONAL_WRITTEN_ID = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
		.get('Written_PL')
		.getRecordTypeId();
    
    private class ParamsBuilder {
        private RI_RenewalPipelineExtractorDto params;
        
        public ParamsBuilder() {
            params = new RI_RenewalPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;
        }
        
        public ParamsBuilder withTagFilter(String[] tags) {
            params.tagFilter = tags;
            return this;
        }
        
        public ParamsBuilder withLobFilter(String[] lobs) {
            params.lobFilter = lobs;
            return this;
        }
        
        public ParamsBuilder withStatusFilter(String[] statuses) {
            params.statusFilter = statuses;
            return this;
        }
        
        public ParamsBuilder withSearchTerm(String term) {
            params.searchTerm = term;
            return this;
        }
        
        public ParamsBuilder withEffectiveDateFilters(Date fromDate, Date toDate) {
            params.effectiveDateFromFilter = fromDate != null ? String.valueOf(fromDate) : null;
            params.effectiveDateToFilter = toDate != null ? String.valueOf(toDate) : null;
            return this;
        }
        
        public ParamsBuilder withExpirationDateFilters(Date fromDate, Date toDate) {
            params.expirationDateFromFilter = fromDate != null ? String.valueOf(fromDate) : null;
            params.expirationDateToFilter = toDate != null ? String.valueOf(toDate) : null;
            return this;
        }
    
        public ParamsBuilder withPremiumRange(String min, String max) {
            params.initialPremiumMinimumFilter = min;
            params.initialPremiumMaximumFilter = max;
            return this;
        }
        
        public RI_RenewalPipelineExtractorDto build() {
            return params;
        }
    }
    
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

        List<User> users = new List<User>();
        
        User accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
		accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
		accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
		accountManagerUser.Id = null;
		accountManagerUser.VRNA__Account_Manager__c = true;
        users.add(accountManagerUser);
        
        // Create users
		User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
		producerUser.Username = 'producerUser@renegadeinsurance.com';
		producerUser.Email = 'producerUser@renegadeinsurance.com';
		producerUser.Id = null;
        users.add(producerUser);

        insert users;
        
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
    static void queryRenewalsWithNoFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().build();
        
        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();
        
        // Verify
        System.assertEquals(1, policies.size(), 'Should return all policies when no filter applied');
    }
    
    @isTest
    static void queryRenewalsWithAllFilters() {
        // First, query to verify tags on policies
        List<VRNA__Policy__c> allPolicies = [SELECT Id, Tag__c, VRNA__Status__c FROM VRNA__Policy__c];
        
        // Setup - use specific tag filter
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new String[]{'Expiring Soon'})
            .withLobFilter(new String[]{'Personal'})
            .withStatusFilter(new String[]{'New'})
            .withSearchTerm('TestAccount')
            .withEffectiveDateFilters(Date.today().addDays(-60), Date.today())
            .withExpirationDateFilters(Date.today(), Date.today().addDays(365))
            .withPremiumRange('500', '3000')
            .build();
        
        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();
        
        // Check that we get a Fresh policy
        System.assert(!policies.isEmpty(), 'Should return at least one matching policy');
        if (!policies.isEmpty()) {
            System.assertEquals('Expiring Soon', policies[0].Renewal_Tag__c, 'Should match tag filter');
        }
    }
    
    @isTest
    static void countRenewalsWithNoFilter() {
        // Setup
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder().build();
        
        // Execute
        Test.startTest();
        Integer count = RI_RenewalPipelineQueryService.countRenewals(params);
        Test.stopTest();
        
        // Verify
        System.assertEquals(1, count, 'Should count all policies when no filter applied');
    }
    
    @isTest
    static void countRenewalsWithAllFilters() {
        // Setup - use specific tag filter
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new String[]{'Expiring Soon'})
            .withLobFilter(new String[]{'Personal'})
            .withStatusFilter(new String[]{'New'})
            .withSearchTerm('TestAccount')
            .withEffectiveDateFilters(Date.today().addDays(-60), Date.today())
            .withExpirationDateFilters(Date.today(), Date.today().addDays(365))
            .withPremiumRange('500', '3000')
            .build();
        
        // Execute
        Test.startTest();
        Integer count = RI_RenewalPipelineQueryService.countRenewals(params);
        Test.stopTest();
        
        // Verify
        System.assert(count > 0, 'Should count at least one matching policy');
    }
    
    @isTest
    static void queryRenewalsWithDateRangeFilters() {
        // Setup - use date range filters
        RI_RenewalPipelineExtractorDto params = new ParamsBuilder()
            .withEffectiveDateFilters(Date.today().addDays(-60), Date.today())
            .withExpirationDateFilters(Date.today(), Date.today().addDays(365))
            .build();
        
        // Execute
        Test.startTest();
        List<VRNA__Policy__c> filteredPolicies = RI_RenewalPipelineQueryService.queryRenewals(params);
        Test.stopTest();
        
        // Verify - we should find policies that match both filters
        System.assert(!filteredPolicies.isEmpty(), 'Should return policies matching both effective and expiration date filters');
        // At least policies[0], policies[1], and policies[5] should match this filter
        System.assert(filteredPolicies.size() >= 1, 'Should find at least 1 policy matching the date filters');
    }
}