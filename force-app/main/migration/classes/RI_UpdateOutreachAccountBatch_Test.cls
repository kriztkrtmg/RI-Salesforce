@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_UpdateOutreachAccountBatch_Test {
    
    /**
     * Given: Account records with Legacy_OutreachId__c
     * When: RI_UpdateOutreachAccountBatch script is run
     * Then: Populate correct account Id in Outreach__c
     **/

    @isTest
    public static void givenAccountWithLegacyOutreachId_WhenRI_UpdateOutreachAccountBatchIsRun_ThenUpdateTheAccountIdOfOutreach(){
     
       	Outreach__c outReachLegacy = new OutReach__c();
        insert outReachLegacy;
        
        Outreach__c outReachNew = new OutReach__c();
        outReachNew.Legacy_OutreachId__c = outReachLegacy.Id;
        insert outReachNew;
 
        Account account = RI_TestUtility.createAccount('Account A');
        account.Legacy_OutreachId__c = outReachLegacy.Id;
        insert account;
        
        
        //ACT: Batch script was run
        Test.startTest();
        Database.executeBatch(new RI_UpdateOutreachAccountBatch());
        Test.stopTest();
        
        //ASSERT: The outreach, partner and inbound lead form should be correctly populated
        Outreach__c patchedOutReach = [SELECT Id, Account__c FROM Outreach__c WHERE Id =: outReachNew.Id];
        System.assertEquals(patchedOutReach.Account__c, account.Id);

    }
}