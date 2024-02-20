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

			RI_Account_AgencyMembersSharing_PF_Batch batchOne = new RI_Account_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(batchOne);
			RI_AccountAM_Sharing_Batch batchTwo = new RI_AccountAM_Sharing_Batch();
			Database.executeBatch(batchTwo);
			// RI_Account_AgencySharingHive batchThree = new RI_Account_AgencySharingHive();
			// Database.executeBatch(batchThree);

			RI_Policy_AgencyMembersSharing_PF_Batch batchFour = new RI_Policy_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(batchFour);
			RI_PolicyAM_Sharing_Batch batchFive = new RI_PolicyAM_Sharing_Batch();
			Database.executeBatch(batchFive);
			// RI_Policy_AgencySharingHive batchSix = new RI_Policy_AgencySharingHive();
			// Database.executeBatch(batchSix);

			RI_IBLF_AgencyMembersSharing_PF_Batch batchSeven = new RI_IBLF_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(batchSeven);
			RI_IBLFAM_Sharing_Batch batchEight = new RI_IBLFAM_Sharing_Batch();
			Database.executeBatch(batchEight);
			// RI_Iblf_AgencySharingHive batchNine = new RI_Iblf_AgencySharingHive();
			// Database.executeBatch(batchNine);
		}
	}
}
