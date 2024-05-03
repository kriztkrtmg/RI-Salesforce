@isTest
private class RI_PolicyRemarketBatch_TEST{
    @isTest
    static void testPolicyRemarketBatch(){
        // Create test policies for Written_P_and_C and Written_PL record types
        RecordType writtenPCRecordType = [SELECT Id
                                          FROM RecordType
                                          WHERE DeveloperName = 'Written_P_and_C' AND SObjectType = 'VRNA__Policy__c'
                                          LIMIT 1];
        RecordType writtenPLRecordType = [SELECT Id
                                          FROM RecordType
                                          WHERE DeveloperName = 'Written_PL' AND SObjectType = 'VRNA__Policy__c'
                                          LIMIT 1];
        User user = RI_TestUtility.createAdminUser();
        user.VRNA__Account_Manager__c = true;
        update user;
        System.runAs(user) {
            
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c writtenPCPolicy = RI_TestUtility.createPolicyWithRecordType(testAccount.Id, RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_COMMERCIAL), Date.today(), Date.today().addDays(89));
        writtenPCPolicy.VRNA__Policy_Type__c = 'Accident';
        writtenPCPolicy.VRNA__Account_Manager__c = user.Id;
        writtenPCPolicy.Approval_Status__c = 'Submitted';
        writtenPCPolicy.VRNA__Status__c = 'Non-Renewed';
        writtenPCPolicy.Signed_Application_provided__c = 'Yes';

        VRNA__Policy__c writtenPLPolicy = RI_TestUtility.createPolicyWithRecordType(testAccount.Id, RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL), Date.today(), Date.today().addDays(35));
        writtenPLPolicy.VRNA__Account_Manager__c = user.Id;
        writtenPLPolicy.Approval_Status__c = 'Submitted';
        writtenPLPolicy.VRNA__Status__c = 'Non-Renewed';
        writtenPLPolicy.Signed_Application_provided__c = 'Yes';

        insert new List<VRNA__Policy__c>{ writtenPCPolicy, writtenPLPolicy };

        // Execute the batch
        Test.startTest();
        RI_PolicyRemarketBatch policyRemarketBatch = new RI_PolicyRemarketBatch(Date.today());
        Database.executeBatch(policyRemarketBatch);
        Test.stopTest();

        // Verify that new policies are created
        Integer newPoliciesCount = [SELECT COUNT()
                                    FROM VRNA__Policy__c 
                                    WHERE RecordType.DeveloperName IN ('Remarket_P_C', 'Remarket_PL')];
        System.assertEquals(2, newPoliciesCount, 'Two policies should have been cloned for remarketing.');
        writtenPLPolicy = [SELECT VRNA__Superseded_By__c FROM VRNA__Policy__c WHERE Id =: writtenPLPolicy.Id];
        writtenPCPolicy = [SELECT VRNA__Superseded_By__c FROM VRNA__Policy__c WHERE Id =: writtenPCPolicy.Id];
        System.assertNotEquals(null, writtenPLPolicy.VRNA__Superseded_By__c, 'Superseded field should be updated.');
        }
    }

}