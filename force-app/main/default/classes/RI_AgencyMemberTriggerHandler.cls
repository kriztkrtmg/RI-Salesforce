public with sharing class RI_AgencyMemberTriggerHandler {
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

	@SuppressWarnings('PMD.EmptyStatementBlock')
	public with sharing class DoNothing implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			// Placeholder class that does nothing
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			if (Schema.sObjectType.Agency__c.isQueryable()) {
				Set<String> agencyTypes = gatherAgencyTypes(current);
				processAgencyTypes(agencyTypes);
			} else {
				System.debug('User does not have read access to Agency__c object');
			}
		}

		// Method to gather unique agency types from the current Agency_Member__c records
		private Set<String> gatherAgencyTypes(Agency_Member__c[] current) {
			Set<String> agencyTypes = new Set<String>();
			for (Agency_Member__c agencyMember : current) {
				agencyTypes.add(getAgencyType(agencyMember));
			}
			return agencyTypes;
		}

		// Method to get the agency type from an Agency_Member__c record
		private String getAgencyType(Agency_Member__c agencyMember) {
			// Assuming Agency__c is a lookup field on Agency_Member__c
			Agency__c agency = [SELECT Agency_Type__c FROM Agency__c WHERE Id = :agencyMember.Agency__c LIMIT 1];
			return (agency != null) ? agency.Agency_Type__c : null;
		}

		// Method to process the set of agency types and execute appropriate batch jobs
		private void processAgencyTypes(Set<String> agencyTypes) {
			if (!agencyTypes.isEmpty()) {
				if (agencyTypes.contains('Retail')) {
					RI_AccountAM_Sharing_Batch accountAMSharingRetailBatch = new RI_AccountAM_Sharing_Batch();
					Database.executeBatch(accountAMSharingRetailBatch);

					RI_PolicyAM_Sharing_Batch policyAMSharingRetailBatch = new RI_PolicyAM_Sharing_Batch();
					Database.executeBatch(policyAMSharingRetailBatch);

					RI_IBLFAM_Sharing_Batch iblfAMSharingRetailBatch = new RI_IBLFAM_Sharing_Batch();
					Database.executeBatch(iblfAMSharingRetailBatch);
				}
				if (agencyTypes.contains('Platform')) {
					RI_Account_AgencyMembersSharing_PF_Batch accountAMSharingPFBatch = new RI_Account_AgencyMembersSharing_PF_Batch();
					Database.executeBatch(accountAMSharingPFBatch);

					RI_Policy_AgencyMembersSharing_PF_Batch policyAMSharingPFBatch = new RI_Policy_AgencyMembersSharing_PF_Batch();
					Database.executeBatch(policyAMSharingPFBatch);

					RI_IBLF_AgencyMembersSharing_PF_Batch iblfAMSharingPFBatch = new RI_IBLF_AgencyMembersSharing_PF_Batch();
					Database.executeBatch(iblfAMSharingPFBatch);
				}
				if (agencyTypes.contains('Hive')) {
					RI_Account_AgencySharingHive accountAMSharingHiveBatch = new RI_Account_AgencySharingHive();
					Database.executeBatch(accountAMSharingHiveBatch);

					RI_Policy_AgencySharingHive policyAMSharingHiveBatch = new RI_Policy_AgencySharingHive();
					Database.executeBatch(policyAMSharingHiveBatch);

					RI_Iblf_AgencySharingHive iblfAMSharingHiveBatch = new RI_Iblf_AgencySharingHive();
					Database.executeBatch(iblfAMSharingHiveBatch);
				}
			}
		}
	}
}
