@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock, PMD.AvoidDeeplyNestedIfStmts' )
@isTest
public class RI_UpdateOwnerBasedOnLegacyIds_TEST {

    @isTest
    public static void givenRecordWithLegacyOwnerId_WhenBatchScriptIsRun_ThenPatchTheOwnerIdInRecord(){
        
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User userA = RI_TestUtility.createUser('User', 'A', profileId);
        User userB = RI_TestUtility.createUser('User', 'B', profileId);
        userA.Id = null;
        userB.Id = null;
        
        List<User> userList = new List<User>();
        userList.add(userA);
        userList.add(userB);
        insert userList;
        
        Account accountRecord;
        
        UserMap__c userMap = new UserMap__c(
        	New_UserId__c = userB.Id,
            Old_UserId__c = userA.Id
        );
        insert userMap;
        System.runAs(userA){
            accountRecord = RI_TestUtility.createAccount('Account A');
            accountRecord.Legacy_ownerId__c = userA.Id;
            insert accountRecord;
        }
        String before_accounts = JSON.serialize(accountRecord);
        System.debug('Accounts records before update: ' + before_accounts);
        
        Test.startTest();
        Database.executeBatch(new RI_UpdateOwnerBasedOnLegacyIds('Account', new List<String>{userA.Id }));
        Test.stopTest();
        
        String after_accounts = JSON.serialize(accountRecord);
        System.debug('Accounts records after update: ' + after_accounts);
        
        accountRecord = [SELECT Id, OwnerId FROM Account WHERE Id =: accountRecord.Id];
        
        System.assertEquals(userB.Id, accountRecord.OwnerId, 'The OwnerId of the Account should be updated.');
        
    }
}