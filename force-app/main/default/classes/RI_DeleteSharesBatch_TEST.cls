@isTest
public without sharing class RI_DeleteSharesBatch_TEST {

    /*@isTest
    static void deleteSharesTest(){
        User subAgent1 = RI_TestUtility.createUser('Agent1_FN', 'Agent1_LN', UserInfo.getProfileId());
        subAgent1.Id = null;
        insert new List<User>{ subAgent1 };

        User_Sharing_Job__c shareJob = new User_Sharing_Job__c();
        shareJob.User_Id__c = subAgent1.Id;
        shareJob.Status__c = 'New';
        insert shareJob;
        Test.startTest();
        {
            Database.executeBatch(new RI_DeleteSharesBatch());
        }
        Test.stopTest();
        User_Sharing_Job__c updatedJob = [SELECT Status__c FROM User_Sharing_Job__c WHERE Id = :shareJob.Id];
        system.assertEquals('Complete', updatedJob.Status__c);
    }*/
}