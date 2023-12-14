@SuppressWarnings('PMD.MethodNamingConventions, PMD.NcssMethodCount, PMD.OneDeclarationPerLine')
@isTest
public class RI_IBLF_AMSharing_PF_Batch_TEST {

    @isTest
    public static void givenPlatFormSubProducerAgencyMembers_WhenBatchScriptIsRun_ThenShareTheInboundLeadFormRecordsWithItsAssociatedPrimaryProducer(){
        //Region-Prepare Test Data: Create Users, Accounts, Contact, Inbound Lead Forms, and Policies
        //Note: since Contact has a master detail lookup with Account, so when sharing is enabled for an Account record then,
        //by default Contact also gets shared.
        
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
        
        //region- producer user
        User userG = RI_TestUtility.createUser('User', 'UserG', profileId);
        userG.Username = userG.Username + 'g';
        userG.Email = userG.Email + 'g';
        userG.Id = null;
        User userH = RI_TestUtility.createUser('User', 'UserH', profileId);
        userH.Username = userH.Username + 'h';
        userH.Email = userH.Email + 'h';
        userH.Id = null;
        //endregion-producer user
        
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
        userList.add(userG);
        userList.add(userH);
        userList.add(userAdmin);
        
        insert userList;
        
        PermissionSet produerPermissionSet = [SELECT Id FROM PermissionSet WHERE Name =: 'RNG_Producer_Permission_Set'];

        List<PermissionSetAssignment> existingPsAssignment = [SELECT Id, AssigneeId, PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId IN : userList AND PermissionSetId =: produerPermissionSet.Id];
        
        Set<Id> userIds = new Set<Id>();
        for(PermissionSetAssignment psAssign : existingPsAssignment){
            userIds.add(psAssign.AssigneeId);
        }

        List<PermissionSetAssignment> permissionSetAssignmentList = new List<PermissionSetAssignment>(); 
        for(User user : userList){
            if(!userIds.contains(user.Id)){
                permissionSetAssignmentList.add(new PermissionSetAssignment(
                    PermissionSetId = produerPermissionSet.Id,
                    AssigneeId = user.Id
                ));
            }
        }
        
        insert permissionSetAssignmentList;
        
        Inbound_Lead_Form__c iblfA, iblfB, iblfC, iblfD, iblfE, iblfF;
        
        Id accountSuspect = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Individual_Account_Suspect_Prospect').getRecordTypeId();
        
        System.runAs(userA){
            
            iblfA = RI_TestUtility.createInboundLeadForm();
            insert iblfA;
        }
        
        System.runAs(userB){
            
            iblfB = RI_TestUtility.createInboundLeadForm();
            insert iblfB;
        }
        
        System.runAs(userC){
            
            iblfC = RI_TestUtility.createInboundLeadForm();
            insert iblfC;
        }
        
        System.runAs(userD){
            
            iblfD = RI_TestUtility.createInboundLeadForm();
            insert iblfD;
        }
        
        System.runAs(userE){
            
            iblfE = RI_TestUtility.createInboundLeadForm();
            insert iblfE;
        }
        
        System.runAs(userF){
            
            iblfF = RI_TestUtility.createInboundLeadForm();
            insert iblfF;
        }
        
        System.runAs(userA){
            Database.SaveResult resultA4 = Database.update(iblfA, false);
            System.assertEquals(true, resultA4.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA8 = Database.update(iblfB, false);
            System.assertEquals(false, resultA8.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA12 = Database.update(iblfC, false);
            System.assertEquals(false, resultA12.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA16 = Database.update(iblfD, false);
            System.assertEquals(false, resultA16.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA20 = Database.update(iblfE, false);
            System.assertEquals(false, resultA20.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA24 = Database.update(iblfF, false);
            System.assertEquals(false, resultA24.isSuccess(), 'The update should not be successful');
            
        }
        
        System.runAs(userAdmin){
            Agency__c agencyA = new Agency__c(
                Agency_Type__c = 'Platform',
                Agency_Status__c = 'Active'
            );
            insert agencyA;
            
            Agency__c agencyB = new Agency__c(
                Agency_Type__c = 'Platform',
                Agency_Status__c = 'Active'
            );
            insert agencyB;
            
            Agency_Member__c memberA = new Agency_Member__c(
            	User__c = userA.Id,
                Agency__c = agencyA.Id,
                Agency_Member_Role__c = 'Subproducer',
                Primary_Producer__c  = userG.Id
            );
            Agency_Member__c memberB = new Agency_Member__c(
            	User__c = userB.Id,
                Agency__c = agencyA.Id,
                Agency_Member_Role__c = 'Subproducer',
                Primary_Producer__c  = userG.Id
            );
            Agency_Member__c memberC = new Agency_Member__c(
            	User__c = userC.Id,
                Agency__c = agencyA.Id,
                Agency_Member_Role__c = 'Subproducer',
                Primary_Producer__c  = userG.Id
            );
            
            
            
            Agency_Member__c memberD = new Agency_Member__c(
            	User__c = userD.Id,
                Agency__c = agencyB.Id,
                Agency_Member_Role__c = 'Subproducer',
                Primary_Producer__c  = userH.Id
            );
            Agency_Member__c memberE = new Agency_Member__c(
            	User__c = userE.Id,
                Agency__c = agencyB.Id,
                Agency_Member_Role__c = 'Subproducer',
                Primary_Producer__c  = userH.Id
            );
            Agency_Member__c memberF = new Agency_Member__c(
            	User__c = userF.Id,
                Agency__c = agencyB.Id,
                Agency_Member_Role__c = 'Subproducer',
                Primary_Producer__c  = userH.Id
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
        Database.executeBatch(new RI_IBLF_AgencyMembersSharing_PF_Batch());
        Test.stopTest();
        
        System.runAs(userA){
            Database.SaveResult resultA4 = Database.update(iblfA, false);
            System.assertEquals(true, resultA4.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA8 = Database.update(iblfB, false);
            System.assertEquals(false, resultA8.isSuccess(), 'The update should not be successful');
            
           //skipping other as too many DML operations cannot be done in a single class
            
            Database.SaveResult resultA24 = Database.update(iblfF, false);
            System.assertEquals(false, resultA24.isSuccess(), 'The update should not be successful');
            
        }
        
        //userG should be able to edit A,B, and C potfixed objects
        System.runAs(userG){
            Database.SaveResult resultA4 = Database.update(iblfA, false);
            System.assertEquals(true, resultA4.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA8 = Database.update(iblfB, false);
            System.assertEquals(true, resultA8.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA12 = Database.update(iblfC, false);
            System.assertEquals(true, resultA12.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA16 = Database.update(iblfD, false);
            System.assertEquals(false, resultA16.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA20 = Database.update(iblfE, false);
            System.assertEquals(false, resultA20.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA24 = Database.update(iblfF, false);
            System.assertEquals(false, resultA24.isSuccess(), 'The update should not be successful');
            
        }
        
         //userH should be able to edit D, E, and F potfixed objects
        System.runAs(userH){
            Database.SaveResult resultA4 = Database.update(iblfA, false);
            System.assertEquals(false, resultA4.isSuccess(), 'The update should not be successful');
            
            Database.SaveResult resultA16 = Database.update(iblfD, false);
            System.assertEquals(true, resultA16.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA20 = Database.update(iblfE, false);
            System.assertEquals(true, resultA20.isSuccess(), 'The update should be successful');
            
            Database.SaveResult resultA24 = Database.update(iblfF, false);
            System.assertEquals(true, resultA24.isSuccess(), 'The update should be successful');
            
        }
        
        List<PermissionSetAssignment> psAssignment = [SELECT Id FROM PermissionSetAssignment WHERE Id IN : permissionSetAssignmentList];
        delete psAssignment;
    }
}