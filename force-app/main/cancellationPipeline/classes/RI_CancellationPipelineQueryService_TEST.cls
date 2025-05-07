/**
 * @description       : Test class for RI_CancellationPipelineQueryService
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 05-07-2025
 * @last modified by  : Sankalpa KC
**/
@isTest
private class RI_CancellationPipelineQueryService_TEST {
    
    private class ParamsBuilder {
        private RI_CancellationPipelineExtractorDto params;
        
        public ParamsBuilder() {
            params = new RI_CancellationPipelineExtractorDto();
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
        
        public ParamsBuilder withDateFilters(Date fromDate, Date toDate) {
            params.cancellationDateFromFilter = fromDate != null ? String.valueOf(fromDate) : null;
            params.cancellationDateToFilter = toDate != null ? String.valueOf(toDate) : null;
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
        
        public RI_CancellationPipelineExtractorDto build() {
            return params;
        }
    }
    
    @testSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = RI_TestUtility.createAccount('TestAccount One');
        insert testAccount;

        Id writtenPL = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
        // Create test Policies with different scenarios
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            // Notice Received - Pending Cancellation without Connected call
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            
            // Engaging - Pending Cancellation with Connected call
            RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false),
            
            // Cancelled - Recent cancellation within 30 days
            RI_TestUtility.createPolicy(testAccount.Id, 'Cancelled', false)
        };

        // Update policy fields
        // Notice Received policy
        policies[0].VRNA__Policy_Type__c = 'Homeowners';
        policies[0].RecordTypeId = writtenPL;
        policies[0].VRNA__Status__c = 'Pending Cancellation';
        policies[0].VRNA__Cancellation_Date__c = Date.today();
        policies[0].VRNA__Initial_Premium_Amount__c = 1000;
        policies[0].Risk_Review_Call_Outcome_Logged__c = 'No Response'; // This will make it "Notice Received"
        policies[0].VRNA__Expiration_Date__c = Date.today().addDays(30);
        policies[0].VRNA__Effective_Date__c = Date.today().addDays(-180); // 6 months before expiration
        policies[0].VRNA__Department__c = 'Personal';

        // Engaging policy
        policies[1].VRNA__Policy_Type__c = 'Flood';
        policies[1].RecordTypeId = writtenPL;
        policies[1].VRNA__Status__c = 'Pending Cancellation';
        policies[1].VRNA__Cancellation_Date__c = Date.today().addDays(15);
        policies[1].VRNA__Initial_Premium_Amount__c = 2000;
        policies[1].Risk_Review_Call_Outcome_Logged__c = 'Connected'; // This will make it "Engaging"
        policies[1].VRNA__Expiration_Date__c = Date.today().addDays(60);
        policies[1].VRNA__Effective_Date__c = Date.today().addDays(-120); // 6 months before expiration
        policies[1].VRNA__Department__c = 'Personal';

        // Cancelled policy
        policies[2].VRNA__Policy_Type__c = 'Homeowners';
        policies[2].RecordTypeId = writtenPL;
        policies[2].VRNA__Status__c = 'Cancelled';
        policies[2].VRNA__Cancellation_Date__c = Date.today().addDays(-15); // Within last 30 days
        policies[2].VRNA__Initial_Premium_Amount__c = 3000;
        policies[2].VRNA__Expiration_Date__c = Date.today().addDays(90);
        policies[2].VRNA__Effective_Date__c = Date.today().addDays(-90); // 6 months before expiration
        policies[2].VRNA__Department__c = 'Personal';

        insert policies;
    }
    
    @isTest
    static void queryPoliciesWithNoFilter() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder().build();
        
        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();
        
        // Verify
        System.assertEquals(3, policies.size(), 'Should return all policies when no filter applied');
    }
    
    @isTest
    static void queryPoliciesWithAllFilters() {
        // First, query to verify tags on policies
        List<VRNA__Policy__c> allPolicies = [SELECT Id, Cancellation_Tag__c, VRNA__Status__c, Risk_Review_Call_Outcome_Logged__c FROM VRNA__Policy__c];
        for(VRNA__Policy__c policy : allPolicies) {
            System.debug('Policy ' + policy.Id + ' - Tag: ' + policy.Cancellation_Tag__c + 
                         ', Status: ' + policy.VRNA__Status__c + 
                         ', Call Outcome: ' + policy.Risk_Review_Call_Outcome_Logged__c);
        }
        
        // Setup - use specific tag filter
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new String[]{'Notice Received'})
            .withLobFilter(new String[]{'Personal'})
            .withStatusFilter(new String[]{'Pending Cancellation'})
            .withSearchTerm('TestAccount')
            .withDateFilters(Date.today().addDays(-30), Date.today().addDays(30))
            .withPremiumRange('500', '3000')
            .build();
        
        // Execute
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();
        
        // Debug output
        System.debug('Policies found: ' + policies.size());
        for(VRNA__Policy__c policy : policies) {
            System.debug('Policy: ' + policy.Id + 
                         ', Status: ' + policy.VRNA__Status__c + 
                         ', Tag: ' + policy.Cancellation_Tag__c);
        }
        
        // Check that we get a Notice Received policy
        System.assert(!policies.isEmpty(), 'Should return at least one matching policy');
        if (!policies.isEmpty()) {
            System.assertEquals('Notice Received', policies[0].Cancellation_Tag__c, 'Should match tag filter');
        }
    }
    
    @isTest
    static void countPoliciesWithNoFilter() {
        // Setup
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder().build();
        
        // Execute
        Test.startTest();
        Integer count = RI_CancellationPipelineQueryService.countPolicies(params);
        Test.stopTest();
        
        // Verify
        System.assertEquals(3, count, 'Should count all policies when no filter applied');
    }
    
    @isTest
    static void countPoliciesWithAllFilters() {
        // Setup - use specific tag filter
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withTagFilter(new String[]{'Notice Received'})
            .withLobFilter(new String[]{'Personal'})
            .withStatusFilter(new String[]{'Pending Cancellation'})
            .withSearchTerm('TestAccount')
            .withDateFilters(Date.today().addDays(-30), Date.today().addDays(30))
            .withPremiumRange('500', '3000')
            .build();
        
        // Execute
        Test.startTest();
        Integer count = RI_CancellationPipelineQueryService.countPolicies(params);
        Test.stopTest();
        
        // Debug output
        System.debug('Policies count: ' + count);
        
        // Verify
        System.assert(count > 0, 'Should count at least one matching policy');
    }
    
    @isTest
    static void queryPoliciesWithDateRangeFilters() {
        // First, update the test data to have specific effective dates
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c LIMIT 3];
        Date today = Date.today();
        
        for (Integer i = 0; i < policies.size(); i++) {
            // Set effective date to be 6 months before expiration date for each policy
            Date expirationDate = today.addDays(30 * (i + 1));
            Date effectiveDate = expirationDate.addMonths(-6);
            
            policies[i].VRNA__Effective_Date__c = effectiveDate;
            policies[i].VRNA__Expiration_Date__c = expirationDate;
        }
        update policies;
        
        // Setup - use date range filters with effective date before expiration date
        RI_CancellationPipelineExtractorDto params = new ParamsBuilder()
            .withEffectiveDateFilters(today.addMonths(-6), today)
            .withExpirationDateFilters(today, today.addMonths(3))
            .build();
        
        // Execute
        Test.startTest();
        List<VRNA__Policy__c> filteredPolicies = RI_CancellationPipelineQueryService.queryPolicies(params);
        Test.stopTest();
        
        // Debug output
        System.debug('Policies with date range filters: ' + filteredPolicies.size());
        for(VRNA__Policy__c policy : filteredPolicies) {
            System.debug('Policy: ' + policy.Id + 
                        ', Effective: ' + policy.VRNA__Effective_Date__c + 
                        ', Expiration: ' + policy.VRNA__Expiration_Date__c);
        }
        
        // Verify - we should find policies that match both filters
        System.assert(!filteredPolicies.isEmpty(), 'Should return policies matching both effective and expiration date filters');
    }
}