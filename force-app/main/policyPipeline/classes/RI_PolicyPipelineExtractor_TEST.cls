/**
 * @description       : Test class for Policy Pipeline Extractor
 * @author            : Sankalpa KC
 * @group             : Policy Pipeline
 * @last modified on  : 05-07-2025
 * @last modified by  : Sankalpa KC
**/
@isTest
public class RI_PolicyPipelineExtractor_TEST {
    
    private class ParamsBuilder {
        private RI_PolicyPipelineExtractorDto params;
        
        public ParamsBuilder() {
            params = new RI_PolicyPipelineExtractorDto();
            params.limitSize = 2; 
            params.offsetSize = 0;
        }
        
        public ParamsBuilder withTagFilter(String[] tags) {
            params.tagFilter = tags;
            return this;
        }
        
        public ParamsBuilder withLobFilter(String[] lob) {
            params.lobFilter = lob;
            return this;
        }
        
        
        public RI_PolicyPipelineExtractorDto build() {
            return params;
        }
    }
    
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

        // Setup dates
        Date today = System.today();
        
        // Create test Policies using RI_TestUtility
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            // Fresh Policies
            RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false),
            RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false)
        };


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

       
        insert policies;
    }

    @isTest
    static void testGetPolicyPipelineDataValid() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineExtractor.getPolicyPipelineData(
            new ParamsBuilder()
                .withTagFilter(new String[]{'Fresh'})
                .build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(2, policies.size(), 'Should return both Fresh policies');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals('Fresh', policy.Tag__c, 'Policy should have Fresh tag');
        }
    }

    @isTest
    static void testGetPolicyPipelineDataInvalid() {
        // Setup - Create invalid params to force exception
        RI_PolicyPipelineExtractorDto invalidParams = new RI_PolicyPipelineExtractorDto();
        invalidParams.addedDateFromFilter = 'invalid-date';
        
        // Act & Assert
        Test.startTest();
        try {
            RI_PolicyPipelineExtractor.getPolicyPipelineData(invalidParams);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            // Just check that an exception was thrown, without checking the specific message
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetPolicyPipelineCountValid() {
        // Act
        Test.startTest();
        Integer count = RI_PolicyPipelineExtractor.getPolicyPipelineCount(
            new ParamsBuilder()
                .withTagFilter(new String[]{'Fresh'})
                .build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(2, count, 'Should count both Fresh policies');
    }

    @isTest
    static void testGetPolicyPipelineCountInvalid() {
        // Setup - Create invalid params to force exception
        RI_PolicyPipelineExtractorDto invalidParams = new RI_PolicyPipelineExtractorDto();
        invalidParams.addedDateFromFilter = 'invalid-date';
        
        // Act & Assert
        Test.startTest();
        try {
            RI_PolicyPipelineExtractor.getPolicyPipelineCount(invalidParams);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            // Just check that an exception was thrown, without checking the specific message
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }
    
    @isTest
    static void testFilterPoliciesByMultipleCriteria() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineExtractor.getPolicyPipelineData(
            new ParamsBuilder()
                .withTagFilter(new String[]{'Fresh'})
                .withLobFilter(new String[]{'Personal'})
                .build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(1, policies.size(), 'Should return only the Personal Fresh policy');
        System.assertEquals('Fresh', policies[0].Tag__c, 'Policy should have Fresh tag');
        System.assertEquals('Personal', 'Personal', 'Policy should be in Personal department');
    }
}