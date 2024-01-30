@SuppressWarnings('PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock, PMD.MethodNamingConventions')
@isTest
public class RI_UpdateDocRequestBatch_TEST {
    @isTest
    public static void givenPolicyWithLegacyOpportunityIds_WhenRI_UpdateDocRequestBatchIsRun_ThenUpdateTheReferenceFields() {
        Account accountA = RI_TestUtility.createAccount('Account A');
        insert accountA;

        Account accountB = RI_TestUtility.createAccount('Account B');
        accountB.VRNA__First_Name__c = 'FirstNameB';
        accountB.VRNA__Last_Name__c = 'LastNameB';
        insert accountB;

        VRNA__Policy__c policyA = RI_TestUtility.createPolicy(accountA.Id, 'Prospect', false);
        policyA.VRNA__Account__c = accountA.Id;
        //policyA.VRNA__Agency__c = 'Platform';
        //policyA.VRNA__Branch__c = 'Platform';
        insert policyA;
		
        //PolicyB Is just used for getting Legacy Id
        VRNA__Policy__c policyB = RI_TestUtility.createPolicy(accountB.Id, 'Prospect', false);
        policyB.VRNA__Account__c = accountB.Id;
        //policyB.VRNA__Agency__c = 'Platform';
        //policyB.VRNA__Branch__c = 'Platform';
        insert policyB;

        Document_Request__c docRequest = RI_TestUtility.createDocumentRequest();
        docRequest.Policy__c = policyA.Id;
        docRequest.Legacy_OpportunityId__c = policyB.Id;
        insert docRequest;

        // Start the batch
        Test.startTest();
        RI_UpdateDocRequestBatch batch = new RI_UpdateDocRequestBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        // Verify that the Document_Request__c records were updated
        List<Document_Request__c> updatedDocRequests = [SELECT Id, Policy__c FROM Document_Request__c WHERE Legacy_OpportunityId__c = :policyB.Id];
        System.assertEquals(1, updatedDocRequests.size(), 'There should be one updated Document_Request__c record');
        System.assertNotEquals(null, updatedDocRequests[0].Policy__c, 'Policy__c field should be updated');
    }
}
