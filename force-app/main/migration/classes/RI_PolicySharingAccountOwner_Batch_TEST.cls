@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_PolicySharingAccountOwner_Batch_TEST {

    @isTest
    public static void givenPolicyRecordOwnedByOtherUser_WhenBatchScriptRun_ShareThePolicyRecordToAccountOwner(){
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User'].Id;
        Id systemAdminId = [SELECT Id FROM Profile WHERE Name = 'System Administrator'].Id;
        
        List<User> userList = new List<User>();
        
        User userA = RI_TestUtility.createUser('User', 'A', profileId);
        userA.Id = null;
        User userB = RI_TestUtility.createUser('User', 'B', systemAdminId);
        userB.Id = null;
        
        userList.add(userA);
        userList.add(userB);
        
        Account accountRecord;
        VRNA__Policy__c policyRecord;
        
        System.runAs(userA){
            accountRecord = RI_TestUtility.createAccount('Account A');
            insert accountRecord;
        }
        
        System.runAs(userB){
            policyRecord = RI_TestUtility.createPolicy(accountRecord.Id, null, false);
            insert policyRecord;
        }
        
        // System.runAs(userA){
        //     Database.SaveResult result = Database.update(policyRecord, false);
        //     System.assertEquals(false, result.isSuccess(), 'The policy update should not be successful.');
        // }
        
        //ACT: Run script
        Test.startTest();
        Database.executeBatch(new RI_PolicySharingAccountOwner_Batch());
        Test.stopTest();
        
        //ASSERT: The account owner should be able to run the batch script
        System.runAs(userA){
            Database.SaveResult result = Database.update(policyRecord, false);
            System.assertEquals(true, result.isSuccess(), 'The policy update should be successful.');
        }
    }
}