public with sharing class RI_AgencyMemberTriggerHandler {
	interface HandleTrigger {
		void handle(Agency_Member__c[] history, Agency_Member__c[] current);
	}

	static Type[] vTable = new List<Type>{
		BeforeInsert.class, // Before Insert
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

	@SuppressWarnings('PMD.EmptyStatementBlock')
	public with sharing class DoNothing implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			// Placeholder class that does nothing
		}
	}

	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			for (Agency_Member__c agencyMember : current) {
				agencyMember.UserAgencyHash__c = (String) agencyMember.User__c + (String) agencyMember.Agency__c;
			}
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			if (Schema.sObjectType.Agency__c.isQueryable()) {
				Set<Id> agencyIds = new Set<Id>();
				Set<String> agencyTypes = new Set<String>();

				// Gather Agency__c record IDs
				for (Agency_Member__c agencyMember : current) {
					agencyIds.add(agencyMember.Agency__c);
				}

				// Gather the unique Agency Types for the agencies in which new members are added
				for (Agency__c agency : [SELECT Agency_Type__c FROM Agency__c WHERE Id IN :agencyIds]) {
					agencyTypes.add(agency.Agency_Type__c);
				}

				processAgencyTypes(agencyTypes);
			} else {
				System.debug('User does not have read access to Agency__c object');
			}
		}

		// Method to process the set of agency types and execute appropriate batch jobs
		private void processAgencyTypes(Set<String> agencyTypes) {
			if (!agencyTypes.isEmpty()) {
				if (agencyTypes.contains(RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL)) {
					processRetailBatches();
				}
				if (agencyTypes.contains(RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM)) {
					processPFBatches();
				}
				if (agencyTypes.contains(RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE)) {
					processHiveBatches();
				}
			}
		}
		private void processRetailBatches() {
			RI_AccountAM_Sharing_Batch accountAMSharingRetailBatch = new RI_AccountAM_Sharing_Batch();
			Database.executeBatch(accountAMSharingRetailBatch);

			RI_PolicyAM_Sharing_Batch policyAMSharingRetailBatch = new RI_PolicyAM_Sharing_Batch();
			Database.executeBatch(policyAMSharingRetailBatch);

			RI_IBLFAM_Sharing_Batch iblfAMSharingRetailBatch = new RI_IBLFAM_Sharing_Batch();
			Database.executeBatch(iblfAMSharingRetailBatch);

			RI_Partner_AMSharing_Retail partnerAMSharingRetailBatch = new RI_Partner_AMSharing_Retail();
			Database.executeBatch(partnerAMSharingRetailBatch);
		}
		private void processPFBatches() {
			RI_Account_AgencyMembersSharing_PF_Batch accountAMSharingPFBatch = new RI_Account_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(accountAMSharingPFBatch);

			RI_Policy_AgencyMembersSharing_PF_Batch policyAMSharingPFBatch = new RI_Policy_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(policyAMSharingPFBatch);

			RI_IBLF_AgencyMembersSharing_PF_Batch iblfAMSharingPFBatch = new RI_IBLF_AgencyMembersSharing_PF_Batch();
			Database.executeBatch(iblfAMSharingPFBatch);

			RI_Partner_AMSharing_Platform partnerAMSharingPFBatch = new RI_Partner_AMSharing_Platform();
			Database.executeBatch(partnerAMSharingPFBatch);
		}
		private void processHiveBatches() {
			RI_Account_AgencySharingHive accountAMSharingHiveBatch = new RI_Account_AgencySharingHive();
			Database.executeBatch(accountAMSharingHiveBatch);

			RI_Policy_AgencySharingHive policyAMSharingHiveBatch = new RI_Policy_AgencySharingHive();
			Database.executeBatch(policyAMSharingHiveBatch);

			RI_Iblf_AgencySharingHive iblfAMSharingHiveBatch = new RI_Iblf_AgencySharingHive();
			Database.executeBatch(iblfAMSharingHiveBatch);

			RI_Partner_AgencySharingHive partnerAMSharingHiveBatch = new RI_Partner_AgencySharingHive();
			Database.executeBatch(partnerAMSharingHiveBatch);
		}
	}

	/*
	public with sharing class AfterDelete implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			RI_AgencySharingDeleteBatch deleteAgencySharingBatch = new RI_AgencySharingDeleteBatch(history);
			Database.executeBatch(deleteAgencySharingBatch);
		}
	}
	*/
}
