trigger RI_AgencyMemberTrigger on Agency_Member__c(
	before insert,
	after insert,
	before update,
	after update,
	after delete
) {
	//RI_AgencyMemberTriggerHandler.execute(Trigger.old, Trigger.new);
	if (Trigger.isDelete) {
		if (Trigger.isAfter) {
			new RI_AgencySharingDeletion(Trigger.old).execute();
		}
	}
	if (Trigger.isInsert) {
		if (Trigger.isAfter) {
			RI_Account_AgencyMembersSharing_PF_Batch batch_one = new RI_Account_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(batch_one);
			RI_AccountAM_Sharing_Batch batch_two = new RI_AccountAM_Sharing_Batch();
			Database.executeBatch(batch_two);

			RI_Policy_AgencyMembersSharing_PF_Batch batch_three = new RI_Policy_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(batch_three);
			RI_PolicyAM_Sharing_Batch batch_four = new RI_PolicyAM_Sharing_Batch();
			Database.executeBatch(batch_four);

			RI_IBLF_AgencyMembersSharing_PF_Batch batch_five = new RI_IBLF_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(batch_five);
			RI_IBLFAM_Sharing_Batch batch_six = new RI_IBLFAM_Sharing_Batch();
			Database.executeBatch(batch_six);
		}
	}
}
