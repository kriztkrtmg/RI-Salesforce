@SuppressWarnings('PMD.EmptyStatementBlock')
public with sharing class RI_AgencyMemberTriggerHandler {
	//  Part A: An Interface
	interface HandleTrigger {
		void handle(Agency_Member__c[] history, Agency_Member__c[] current);
	}

	static Type[] vTable = new List<Type>{
		DoNothing.class, // Before Insert
		AfterInsert.class, // After Insert
		DoNothing.class, // Before Update
		DoNothing.class, // After Update
		DoNothing.class, // Before Delete
		DoNothing.class, // After Delete
		DoNothing.class, // Before Undelete
		DoNothing.class // After Undelete
	};

	public static void execute(Agency_Member__c[] history, Agency_Member__c[] current) {
		((HandleTrigger) (vTable[
					(Trigger.isBefore ? 0 : 1) +
					(Trigger.isInsert ? 0 : Trigger.isUpdate ? 2 : Trigger.isDelete ? 4 : 6)
				]
				.newInstance()))
			.handle(history, current);
	}

	//  This does nothing. It acts as a placeholder and runs quickly.
	public with sharing class DoNothing implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			// RI_AgencyMemberHelper.calculateSharesForMembers(history, current);

			RI_Account_AgencyMembersSharing_PF_Batch accountAMSharingPFBatch = new RI_Account_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(accountAMSharingPFBatch);
			RI_AccountAM_Sharing_Batch accountAMSharingRetailBatch = new RI_AccountAM_Sharing_Batch();
			Database.executeBatch(accountAMSharingRetailBatch);
			// RI_Account_AgencySharingHive accountAMSharingHiveBatch = new RI_Account_AgencySharingHive();
			// Database.executeBatch(accountAMSharingHiveBatch);

			RI_Policy_AgencyMembersSharing_PF_Batch policyAMSharingPFBatch = new RI_Policy_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(policyAMSharingPFBatch);
			RI_PolicyAM_Sharing_Batch policyAMSharingRetailBatch = new RI_PolicyAM_Sharing_Batch();
			Database.executeBatch(policyAMSharingRetailBatch);
			// RI_Policy_AgencySharingHive policyAMSharingHiveBatch = new RI_Policy_AgencySharingHive();
			// Database.executeBatch(policyAMSharingHiveBatch);

			RI_IBLF_AgencyMembersSharing_PF_Batch iblfAMSharingPFBatch = new RI_IBLF_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(iblfAMSharingPFBatch);
			RI_IBLFAM_Sharing_Batch iblfAMSharingRetailBatch = new RI_IBLFAM_Sharing_Batch();
			Database.executeBatch(iblfAMSharingRetailBatch);
			// RI_Iblf_AgencySharingHive iblfAMSharingHiveBatch = new RI_Iblf_AgencySharingHive();
			// Database.executeBatch(iblfAMSharingHiveBatch);
		}
	}
}
