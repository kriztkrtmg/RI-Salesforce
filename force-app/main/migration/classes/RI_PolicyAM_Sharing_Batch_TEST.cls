@SuppressWarnings('PMD.MethodNamingConventions, PMD.NcssMethodCount, PMD.OneDeclarationPerLine')
@isTest
public class RI_PolicyAM_Sharing_Batch_TEST {

    @isTest
    public static void givenAgencyWithAgencyMembers_WhenBatchScriptIsRun_ThenShareThePolicyRecordsWithAgencyMembers(){
        //Arrange: Create Users, Accounts, Contacts, Inbound Lead Forms
        
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User'].Id;
        Id profileAdminId = [SELECT Id FROM Profile WHERE Name = 'System Administrator'].Id;
        List<User> userList = new List<User>();
        
        User userA = RI_TestUtility.createUser('User', 'UserA', profileId);
        userA.Username = userA.Username + 'a';
        userA.Email = userA.Email + 'a';
        userA.Id = null;
        User userB = RI_TestUtility.createUser('User', 'UserB', profileId);
        userB.Username = userB.Username + 'b';
        userB.Email = userB.Email + 'b';
        userB.Id = null;
        User userC = RI_TestUtility.createUser('User', 'UserC', profileId);
        userC.Username = userC.Username + 'c';
        userC.Email = userC.Email + 'c';
        userC.Id = null;
        
        User userD = RI_TestUtility.createUser('User', 'UserD', profileId);
        userD.Username = userD.Username + 'd';
        userD.Email = userD.Email + 'd';
        userD.Id = null;
        User userE = RI_TestUtility.createUser('User', 'UserE', profileId);
        userE.Username = userE.Username + 'e';
        userE.Email = userE.Email + 'e';
        userE.Id = null;
        User userF = RI_TestUtility.createUser('User', 'UserF', profileId);
        userF.Username = userF.Username + 'f';
        userF.Email = userF.Email + 'f';
        userF.Id = null;
        
        user userAdmin = RI_TestUtility.createUser('Admin', 'UserUser', profileAdminId);
        userAdmin.Username = userAdmin.Username + 'admin';
        userAdmin.Email = userAdmin.Email + 'admin';
        userAdmin.Id = null;
        
        userList.add(userA);
        userList.add(userB);
        userList.add(userC);
        userList.add(userD);
        userList.add(userE);
        userList.add(userF);
        userList.add(userAdmin);
        
        insert userList;
        
        PermissionSet produerPermissionSet = [SELECT Id FROM PermissionSet WHERE Name =: 'RNG_Producer_Permission_Set'];
        
        List<PermissionSetAssignment> permissionSetAssignmentList = new List<PermissionSetAssignment>(); 
        for(User user : userList){
            permissionSetAssignmentList.add(new PermissionSetAssignment(
            	PermissionSetId = produerPermissionSet.Id,
                AssigneeId = user.Id
            ));
        }

        Database.insert(permissionSetAssignmentList, false);
        
        Account accountA, accountB, accountC, accountD, accountE, accountF;
        Contact contactA, contactB, contactC, contactD, contactE, contactF;
        VRNA__Policy__c policyA, policyB, policyC, policyD, policyE, policyF;
        Inbound_Lead_Form__c iblfA, iblfB, iblfC, iblfD, iblfE, iblfF;
        
        Id accountSuspect = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Individual_Account_Suspect_Prospect').getRecordTypeId();
        
        System.runAs(userA){
            accountA = RI_TestUtility.createAccount('Account A');
            accountA.VRNA__Email__c = 'account.a@example.com';
            accountA.Phone = '8882221212';
            accountA.Id = null;
            accountA.RecordTypeId = accountSuspect;
            insert accountA;
            
            policyA = RI_TestUtility.createPolicy(accountA.Id, null, false);
            policyA.Id = null;
            insert policyA;
        }
        
        System.runAs(userB){
            accountB = RI_TestUtility.createAccount('Account B');
            accountB.VRNA__Email__c = 'account.b@example.com';
            accountB.Phone = '8881212333';
            accountB.Id = null;
            accountA.RecordTypeId = accountSuspect;
            insert accountB;
            
            policyB = RI_TestUtility.createPolicy(accountB.Id, null, false);
            policyB.Id = null;
            insert policyB;
        }
        
        System.runAs(userC){
            accountC = RI_TestUtility.createAccount('Account C');
            accountC.VRNA__Email__c = 'account.c@example.com';
            accountC.Phone = '8889898765';
            accountC.Id = null;
            accountA.RecordTypeId = accountSuspect;
            insert accountC;
            
            policyC = RI_TestUtility.createPolicy(accountC.Id, null, false);
            policyC.Id = null;
            insert policyC;
        }
        
        System.runAs(userD){
            accountD = RI_TestUtility.createAccount('Account D');
            accountD.VRNA__Email__c = 'account.d@example.com';
            accountD.Phone = '8881200234';
            accountD.Id = null;
            accountA.RecordTypeId = accountSuspect;
            insert accountD;
            
            policyD = RI_TestUtility.createPolicy(accountD.Id, null, false);
            policyD.Id = null;
            insert policyD;
        }
        
        System.runAs(userE){
            accountE = RI_TestUtility.createAccount('Account E');
            accountE.VRNA__Email__c = 'account.e@example.com';
            accountE.Phone = '8881233434';
            accountE.Id = null;
            accountA.RecordTypeId = accountSuspect;
            insert accountE;
            
            policyE = RI_TestUtility.createPolicy(accountE.Id, null, false);
            policyE.Id = null;
            insert policyE;
        }
        
        System.runAs(userF){
            accountF = RI_TestUtility.createAccount('Account F');
            accountF.VRNA__Email__c = 'account.f@example.com';
            accountF.Phone = '8886681989';
            accountF.Id = null;
            accountA.RecordTypeId = accountSuspect;
            insert accountF;
            
            policyF = RI_TestUtility.createPolicy(accountF.Id, null, false);
            policyF.Id = null;
            insert policyF;
        }
        
        System.runAs(userA){
            Database.SaveResult resultA3 = Database.update(policyA, false);
            System.assertEquals(true, resultA3.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA7 = Database.update(policyB, false);
            System.assertEquals(false, resultA7.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA11 = Database.update(policyC, false);
            System.assertEquals(false, resultA11.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA15 = Database.update(policyD, false);
            System.assertEquals(false, resultA15.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA19 = Database.update(policyE, false);
            System.assertEquals(false, resultA19.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA23 = Database.update(policyF, false);
            System.assertEquals(false, resultA23.isSuccess(), 'The update should not be successful');
            
        }
        
        System.runAs(userB){
            Database.SaveResult resultA3 = Database.update(policyA, false);
            System.assertEquals(false, resultA3.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA7 = Database.update(policyB, false);
            System.assertEquals(true, resultA7.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA11 = Database.update(policyC, false);
            System.assertEquals(false, resultA11.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA15 = Database.update(policyD, false);
            System.assertEquals(false, resultA15.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA19 = Database.update(policyE, false);
            System.assertEquals(false, resultA19.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA23 = Database.update(policyF, false);
            System.assertEquals(false, resultA23.isSuccess(), 'The update should not be successful');
            
        }
        
        System.runAs(userAdmin){
            Agency__c agencyA = new Agency__c(
                Agency_Type__c = 'Retail',
                Agency_Status__c = 'Active'
            );
            insert agencyA;
            
            Agency__c agencyB = new Agency__c(
                Agency_Type__c = 'Retail',
                Agency_Status__c = 'Active'
            );
            insert agencyB;
            
            Agency_Member__c memberA = new Agency_Member__c(
            	User__c = userA.Id,
                Agency__c = agencyA.Id,
                Agency_Member_Role__c = 'Producer'
            );
            Agency_Member__c memberB = new Agency_Member__c(
            	User__c = userB.Id,
                Agency__c = agencyA.Id,
                Agency_Member_Role__c = 'Producer'
            );
            Agency_Member__c memberC = new Agency_Member__c(
            	User__c = userC.Id,
                Agency__c = agencyA.Id,
                Agency_Member_Role__c = 'Producer'
            );
            Agency_Member__c memberD = new Agency_Member__c(
            	User__c = userD.Id,
                Agency__c = agencyB.Id,
                Agency_Member_Role__c = 'Producer'
            );
            Agency_Member__c memberE = new Agency_Member__c(
            	User__c = userE.Id,
                Agency__c = agencyB.Id,
                Agency_Member_Role__c = 'Producer'
            );
            Agency_Member__c memberF = new Agency_Member__c(
            	User__c = userF.Id,
                Agency__c = agencyB.Id,
                Agency_Member_Role__c = 'Producer'
            );
            List<Agency_Member__c> agencyMemberList = new List<Agency_Member__c>();
            agencyMemberList.add(memberA);
            agencyMemberList.add(memberB);
            agencyMemberList.add(memberC);
            agencyMemberList.add(memberD);
            agencyMemberList.add(memberE);
            agencyMemberList.add(memberF);
            insert agencyMemberList;
        }
        
        Test.startTest();
        Database.executeBatch(new RI_PolicyAM_Sharing_Batch());
        Test.stopTest();
        
        System.runAs(userA){
            Database.SaveResult resultA3 = Database.update(policyA, false);
            System.assertEquals(true, resultA3.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA7 = Database.update(policyB, false);
            System.assertEquals(true, resultA7.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA11 = Database.update(policyC, false);
            System.assertEquals(true, resultA11.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA15 = Database.update(policyD, false);
            System.assertEquals(false, resultA15.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA19 = Database.update(policyE, false);
            System.assertEquals(false, resultA19.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA23 = Database.update(policyF, false);
            System.assertEquals(false, resultA23.isSuccess(), 'The update should not be successful');
            
        }
        
        System.runAs(userB){
            Database.SaveResult resultA3 = Database.update(policyA, false);
            System.assertEquals(true, resultA3.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA7 = Database.update(policyB, false);
            System.assertEquals(true, resultA7.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA11 = Database.update(policyC, false);
            System.assertEquals(true, resultA11.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA15 = Database.update(policyD, false);
            System.assertEquals(false, resultA15.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA19 = Database.update(policyE, false);
            System.assertEquals(false, resultA19.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA23 = Database.update(policyF, false);
            System.assertEquals(false, resultA23.isSuccess(), 'The update should not be successful');
            
        }

        List<PermissionSetAssignment> psAssignment = [SELECT Id FROM PermissionSetAssignment WHERE Id IN : permissionSetAssignmentList];
        delete psAssignment;
        
        
    }
}