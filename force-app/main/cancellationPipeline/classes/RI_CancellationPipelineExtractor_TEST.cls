/**
 * @description       : Test class for Cancellation Pipeline Extractor
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 05-15-2025
 * @last modified by  : Sankalpa KC
**/
@isTest
public class RI_CancellationPipelineExtractor_TEST {
    
    private class ParamsBuilder {
        private RI_CancellationPipelineExtractorDto params;
        
        public ParamsBuilder() {
            params = new RI_CancellationPipelineExtractorDto();
            params.limitSize = 2; 
            params.offsetSize = 0;
        }
        
        public ParamsBuilder withTagFilter(String[] tags) {
            params.tagFilter = tags;
            return this;
        }
        
        public RI_CancellationPipelineExtractorDto build() {
            return params;
        }
    }
    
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
        policies[0].VRNA__Department__c = 'Personal';

        // Engaging policy
        policies[1].VRNA__Policy_Type__c = 'Flood';
        policies[1].RecordTypeId = writtenPL;
        policies[1].VRNA__Status__c = 'Pending Cancellation';
        policies[1].VRNA__Cancellation_Date__c = Date.today().addDays(15);
        policies[1].VRNA__Initial_Premium_Amount__c = 2000;
        policies[1].Risk_Review_Call_Outcome_Logged__c = 'Connected'; // This will make it "Engaging"
        policies[1].VRNA__Expiration_Date__c = Date.today().addDays(60);
        policies[1].VRNA__Department__c = 'Personal';

        // Cancelled policy
        policies[2].VRNA__Policy_Type__c = 'Homeowners';
        policies[2].RecordTypeId = writtenPL;
        policies[2].VRNA__Status__c = 'Cancelled';
        policies[2].VRNA__Cancellation_Date__c = Date.today().addDays(-15); // Within last 30 days
        policies[2].VRNA__Initial_Premium_Amount__c = 3000;
        policies[2].VRNA__Expiration_Date__c = Date.today().addDays(90);
        policies[2].VRNA__Department__c = 'Personal';

        insert policies;
    }

    @isTest
    static void testGetCancellationPipelineDataValid() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(
            new ParamsBuilder()
                .withTagFilter(new String[]{'Notice Received'})
                .build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(1, policies.size(), 'Should return only Notice Received policy');
        System.assertEquals('Notice Received', policies[0].Cancellation_Tag__c, 'Policy should have Notice Received tag');
    }

    @isTest
    static void testGetCancellationPipelineDataInvalid() {
        // Setup - Create invalid params to force exception
        RI_CancellationPipelineExtractorDto invalidParams = new RI_CancellationPipelineExtractorDto();
        invalidParams.cancellationDateFromFilter = 'invalid-date';
        
        // Act & Assert
        Test.startTest();
        try {
            RI_CancellationPipelineExtractor.getCancellationPipelineData(invalidParams);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            // Just check that an exception was thrown, without checking the specific message
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetCancellationPipelineCountValid() {
        // Act
        Test.startTest();
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(
            new ParamsBuilder()
                .withTagFilter(new String[]{'Notice Received'})
                .build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(1, count, 'Should count only Notice Received policy');
    }

    @isTest
    static void testGetCancellationPipelineCountInvalid() {
        // Setup - Create invalid params to force exception
        RI_CancellationPipelineExtractorDto invalidParams = new RI_CancellationPipelineExtractorDto();
        invalidParams.cancellationDateFromFilter = 'invalid-date';
        
        // Act & Assert
        Test.startTest();
        try {
            RI_CancellationPipelineExtractor.getCancellationPipelineCount(invalidParams);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            // Just check that an exception was thrown, without checking the specific message
            System.assert(true, 'Exception was thrown as expected');
        }
        Test.stopTest();
    }
}