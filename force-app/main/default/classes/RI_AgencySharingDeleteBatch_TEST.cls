@SuppressWarnings('PMD.NcssMethodCount,PMD.OneDeclarationPerLine')
@isTest
public class RI_AgencySharingDeleteBatch_TEST {
    @isTest
    public static void agencyMemberSharingDelete() {

        Id profileId = [SELECT Id FROM Profile WHERE Name = 'Veruna Lite User'].Id;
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
		

		user userAdmin = RI_TestUtility.createUser('Admin', 'UserUser', profileAdminId);
		userAdmin.Username = userAdmin.Username + 'admin';
		userAdmin.Email = userAdmin.Email + 'admin';
		userAdmin.Id = null;

		userList.add(userA);
		userList.add(userB);
		userList.add(userAdmin);

		insert userList;

		PermissionSet produerPermissionSet = [SELECT Id FROM PermissionSet WHERE Name = :'RNG_Producer_Permission_Set'];

		List<PermissionSetAssignment> permissionSetAssignmentList = new List<PermissionSetAssignment>();
		for (User user : userList) {
			permissionSetAssignmentList.add(
				new PermissionSetAssignment(PermissionSetId = produerPermissionSet.Id, AssigneeId = user.Id)
			);
		}

		Database.insert(permissionSetAssignmentList, false);

        Account accountA, accountB, accountC, accountD, accountE, accountF;
        VRNA__Policy__c policyA, policyB, policyC, policyD, policyE, policyF;
        Inbound_Lead_Form__c iblfA, iblfB, iblfC, iblfD, iblfE, iblfF;


        Id accountSuspect = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
			.get('Individual_Account_Suspect_Prospect')
			.getRecordTypeId();

		System.runAs(userA) {
			accountA = RI_TestUtility.createAccount('Account A');
			accountA.VRNA__Email__c = 'account.a@example.com';
			accountA.Phone = '8882221212';
			accountA.Id = null;
			accountA.RecordTypeId = accountSuspect;
			insert accountA;

            policyA = RI_TestUtility.createPolicy(accountA.Id, null, false);
            insert policyA;

            iblfA = RI_TestUtility.createInboundLeadForm(userA);
			insert iblfA;
		}

        System.runAs(userB) {
			accountB = RI_TestUtility.createAccount('Account B');
			accountB.VRNA__Email__c = 'account.b@example.com';
			accountB.Phone = '8881212333';
			accountB.Id = null;
			accountB.RecordTypeId = accountSuspect;
			insert accountB;

            policyB = RI_TestUtility.createPolicy(accountB.Id, null, false);
            insert policyB;

            iblfB = RI_TestUtility.createInboundLeadForm(userB);
			insert iblfB;
		}

        

        System.runAs(userAdmin) {
            Agency__c agencyA = new Agency__c(Agency_Type__c = 'Retail', Agency_Status__c = 'Active');
			insert agencyA;


            Agency_Member__c memberA = new Agency_Member__c(
                User__c = userA.Id,
                Agency__c = agencyA.Id,
                Agency_Member_Role__c = 'Producer'
            );

            Agency_Member__c memberB = new Agency_Member__c(
				User__c = userB.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Subproducer',
				Primary_Producer__c = userA.Id
			);

            
            List<Agency_Member__c> agencyMemberList = new List<Agency_Member__c>();
			agencyMemberList.add(memberA);
			agencyMemberList.add(memberB);
			insert agencyMemberList;
        }

        System.runAs(userAdmin) {
            List<Agency_Member__c> membersToDelete = [SELECT Id, User__c FROM Agency_Member__c WHERE User__c = :userB.Id];
            Test.startTest();
            delete membersToDelete;
            Test.stopTest();
        }

        System.runAs(userB) {
            Database.SaveResult resultA1 = Database.update(accountA, false);
            System.assertEquals(false, resultA1.isSuccess(), 'The update should not be successful');

            Database.SaveResult resultA2 = Database.update(policyA, false);
            System.assertEquals(false, resultA2.isSuccess(), 'The update should not be successful');

            Database.SaveResult resultA3 = Database.update(iblfA, false);
            System.assertEquals(false, resultA3.isSuccess(), 'The update should not be successful');
        }


    }
}