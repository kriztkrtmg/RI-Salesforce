@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_UpdateDocRequestBatch_TEST {
    @isTest
    public static void givenPolicyWithLegacyOpportunityIds_WhenRI_UpdateDocRequestBatchIsRun_ThenUpdateTheReferenceFields(){
        //Create Policies with indexed Legacy_OpportunityId__c
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
        for(Integer i = 0; i < 5; i++) {
            policies.add(new VRNA__Policy__c(Legacy_OpportunityId__c = 'LegacyId' + i));
        }
        insert policies;
        
        //Create Document records with indexed Legacy_OpportunityId__c
        List<Document_Request__c> docRequests = new List<Document_Request__c>();
        for(Integer i = 0; i < 5; i++) {
            Document_Request__c docRequestRecord = RI_TestUtility.createDocumentRequest(false);
            docRequestRecord.Legacy_OpportunityId__c = 'LegacyId' + i;
        	docRequestRecord.Status__c = 'New';
        	docRequestRecord.Type__c = 'Personal';
        	docRequestRecord.Product_Type__c = 'AUTO';
        	docRequestRecord.Document_Types__c = 'Drivers_License';
        	docRequestRecord.Other_Documents__c = 'Other Doc, Birth Certificate';
            docRequests.add(docRequestRecord);
        }
        insert docRequests;
        
        //Start the batch job
        Test.startTest();
        RI_UpdateDocRequestBatch batchjob = new RI_UpdateDocRequestBatch();
        Database.executeBatch(batchJob);
        Test.stopTest();
        
        //Verify that Document records are updated correctly
        List<Document_Request__c> updatedDocRequests = [SELECT Id, Legacy_OpportunityId__c, Policy__c FROM Document_Request__c];
        for (Integer i = 0; i < 5; i++) {
            // Assuming Legacy_OpportunityId__c values are unique
            System.assertEquals(updatedDocRequests[i].Policy__c, policies[i].Id);
        }
    }
}