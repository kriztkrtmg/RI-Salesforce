@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity')
public with sharing class RI_Inbound_Lead_Form {
	interface HandleTrigger {
		void handle(Inbound_Lead_Form__c[] history, Inbound_Lead_Form__c[] current);
	}

	static Type[] vTable = new List<Type>{
		DoNothing.class, // Before Insert
		AfterInsert.class, // After Insert
		DoNothing.class, // Before Update
		AfterUpdate.class, // After Update
		DoNothing.class, // Before Delete
		DoNothing.class, // After Delete
		DoNothing.class, // Before Undelete
		DoNothing.class // After Undelete
	};

	public static void execute(Inbound_Lead_Form__c[] history, Inbound_Lead_Form__c[] current) {
		((HandleTrigger) (vTable[
					(Trigger.isBefore ? 0 : 1) +
					(Trigger.isInsert ? 0 : Trigger.isUpdate ? 2 : Trigger.isDelete ? 4 : 6)
				]
				.newInstance()))
			.handle(history, current);
	}

	public with sharing class DoNothing implements HandleTrigger {
		public void handle(Inbound_Lead_Form__c[] history, Inbound_Lead_Form__c[] current) {
			// Placeholder class that does nothing
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Inbound_Lead_Form__c[] history, Inbound_Lead_Form__c[] current) {
			createInboundLeadForm(current);
			shareIBLFWithAgencyMembers(current);
		}
	}

	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(Inbound_Lead_Form__c[] history, Inbound_Lead_Form__c[] current) {
			updateInboundLeadForm(history, current);
			List<Inbound_Lead_Form__c> ownerUpdatedIBLFs = new List<Inbound_Lead_Form__c>();
			Map<Id, Inbound_Lead_Form__c> historyMap = new Map<Id, Inbound_Lead_Form__c>(history);
			for (Inbound_Lead_Form__c iblf : current) {
				if (iblf.OwnerId != historyMap.get(iblf.Id).OwnerId) {
					ownerUpdatedIBLFs.add(iblf);
				}
			}
			if (ownerUpdatedIBLFs.size() > 0){
				shareIBLFWithAgencyMembers(ownerUpdatedIBLFs);
			}
		}
	}

	/**
	 * Method to create Inbound Lead Form
	 */
	private static void createInboundLeadForm(Inbound_Lead_Form__c[] iblfList) {
		Map<Id, RI_InboundLeadFormPostRequest> formPostRequests = new Map<Id, RI_InboundLeadFormPostRequest>();
		Map<Id, Id> userIdByInboundLeadFormIds = new Map<Id, Id>();
		List<Id> userIds = new List<Id>();
		// Here we're gathering all of the OwnerIds to be able to map the Users
		// to Inbound Lead Forms when creating the POST Wrappers.
		// out the Owner's User record for each Inbound Lead Form.
		for (Inbound_Lead_Form__c inboundLeadForm : iblfList) {
			userIds.add(inboundLeadForm.OwnerId);
		}

		Map<Id, User> userByUserIds = new Map<Id, User>(RI_UserSelector.getUsersByIds(userIds));

		if (userByUserIds.isEmpty()) {
			return;
		}

		List<Id> referralPartnerIds = RI_InboundLeadForm_RequestHelper.getPartnerIds(iblfList);
		//partnerId vs referral partner's map
		Map<Id, Partner__c> referralPartnersMap = new Map<Id, Partner__c>(
			RI_PartnerSelector.getPartnersByPartnerIds(referralPartnerIds)
		);

		Map<Id, Inbound_Lead_Form_Branding__c> userVsBranding = new Map<Id, Inbound_Lead_Form_Branding__c>(
			RI_InboundLeadFormBrandingSelector.getInboundLeadFormBrandingForUsers(userIds)
		);
		for (Inbound_Lead_Form__c inboundLeadForm : iblfList) {
			if (userByUserIds.containsKey(inboundLeadForm.OwnerId)) {
				Partner__c referralPartner = referralPartnersMap.get(inboundLeadForm.Partner__c);
				Inbound_Lead_Form_Branding__c branding = userVsBranding.get(inboundLeadForm.OwnerId);
				RI_InboundLeadFormMeta meta = new RI_InboundLeadFormMeta();
				meta.agent = userByUserIds.get(inboundLeadForm.OwnerId);
				meta.partner = referralPartner;
				meta.branding = branding;
				formPostRequests.put(
					inboundLeadForm.Id,
					RI_InboundLeadForm_RequestHelper.buildPostRequest(inboundLeadForm, meta)
				);
			}
		}

		if (formPostRequests.isEmpty()) {
			return;
		}

		if (!Test.isRunningTest()) {
			System.enqueueJob(new RI_InboundLeadFormPostQueueable(formPostRequests));
		}
	}

	/**
	 * Method to update Inbound Lead Form
	 */
	private static void updateInboundLeadForm(Inbound_Lead_Form__c[] iblfListOld, Inbound_Lead_Form__c[] iblfListNew) {
		Map<Id, RI_InboundLeadFormPutRequest> formPutRequestsByIds = new Map<Id, RI_InboundLeadFormPutRequest>();
		List<Inbound_Lead_Form__c> inboundLeadFormsForRequests = new List<Inbound_Lead_Form__c>();
		List<Id> userIds = new List<Id>();

		Map<Id, Inbound_Lead_Form__c> oldInboundLeadFormMap = new Map<Id, Inbound_Lead_Form__c>(iblfListOld);
		for (Inbound_Lead_Form__c updatedInboundLeadForm : iblfListNew) {
			// Check for updates to the three fields that we get back from the API Response:
			// QR_Code__c, UUID__c for Campaign Id, Link__c, then if those aren't being populated,
			// then create the wrappers to callout to PUT the Inbound Lead Form in Insured API
			if (
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).QR_Code__c != updatedInboundLeadForm.QR_Code__c &&
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).UUID__c != updatedInboundLeadForm.UUID__c &&
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Link__c != updatedInboundLeadForm.Link__c
			) {
				continue;
			} else if (
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Name == updatedInboundLeadForm.Name &&
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Template__c ==
				updatedInboundLeadForm.Template__c &&
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Source__c == updatedInboundLeadForm.Source__c &&
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Type__c == updatedInboundLeadForm.Type__c &&
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Partner__c == updatedInboundLeadForm.Partner__c &&
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Active__c == updatedInboundLeadForm.Active__c &&
				oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).OwnerId == updatedInboundLeadForm.OwnerId
			) {
				// Continuing so we don't end up in an infinite loop after the insert and POST callout.
				continue;
			}
			userIds.add(updatedInboundLeadForm.OwnerId);
			inboundLeadFormsForRequests.add(updatedInboundLeadForm);
		}
		// Now to query out the Users for Owner User details
		Map<Id, User> userByUserIds = new Map<Id, User>(RI_UserSelector.getUsersByIds(userIds));
		if (userByUserIds.isEmpty()) {
			return;
		}

		List<Id> referralPartnerIds = RI_InboundLeadForm_RequestHelper.getPartnerIds(iblfListNew);

		Map<Id, Partner__c> referralPartnersMap = new Map<Id, Partner__c>(
			RI_PartnerSelector.getPartnersByPartnerIds(referralPartnerIds)
		);
		Map<Id, Inbound_Lead_Form_Branding__c> userVsBranding = new Map<Id, Inbound_Lead_Form_Branding__c>(
			RI_InboundLeadFormBrandingSelector.getInboundLeadFormBrandingForUsers(userIds)
		);

		for (Inbound_Lead_Form__c inboundLeadForm : inboundLeadFormsForRequests) {
			if (userByUserIds.containsKey(inboundLeadForm.OwnerId)) {
				Partner__c referralPartner = referralPartnersMap.get(inboundLeadForm.Partner__c);
				Inbound_Lead_Form_Branding__c branding = userVsBranding.get(inboundLeadForm.OwnerId);
				RI_InboundLeadFormMeta meta = new RI_InboundLeadFormMeta();
				meta.agent = userByUserIds.get(inboundLeadForm.OwnerId);
				meta.partner = referralPartner;
				meta.branding = branding;
				formPutRequestsByIds.put(
					inboundLeadForm.Id,
					RI_InboundLeadForm_RequestHelper.buildPutRequest(inboundLeadForm, meta)
				);
			}
		}

		if (formPutRequestsByIds.isEmpty()) {
			return;
		}

		// Pass this into a queueable with the list of wrappers to send
		if (!Test.isRunningTest()) {
			System.enqueueJob(new RI_InboundLeadFormPutQueueable(formPutRequestsByIds));
		}
	}

	/**
	 * Method to share IBLF records with Agency Members
	 */
	private static void shareIBLFWithAgencyMembers(Inbound_Lead_Form__c[] iblfList) {
		// Listing out all the IBLF's owner Ids
		Set<Id> iblfOwnerIdsSet = new Set<Id>();
		for (Inbound_Lead_Form__c iblf : iblfList) {
			iblfOwnerIdsSet.add(iblf.OwnerId);
		}

		Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Helper.getAgencyMemberAgencyMap(iblfOwnerIdsSet);
		Set<Id> allAgencyIds = RI_AMSharing_Helper.getAllAgencyIds(agencyMemberAgencyMap);
		Map<Id, Agency__c> agencyInfoForAgencies = RI_AMSharing_Helper.getAgencyInfoForAgencies(allAgencyIds);
		Map<Id, RI_AMSharing_Helper.MapsWrapperForAMSharing> agencyWiseMapsWrapper = RI_AMSharing_Helper.getAgencyWiseMapsWrapper(
			allAgencyIds
		);

		List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();

		for (Inbound_Lead_Form__c iblf : iblfList) {
			if (agencyMemberAgencyMap.containsKey(iblf.OwnerId)) {
				Set<Id> iblfOwnerAgencyIds = agencyMemberAgencyMap.get(iblf.OwnerId);
				for (Id agencyId : iblfOwnerAgencyIds) {
					if (
						agencyInfoForAgencies.get(agencyId).Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
					) {
						iblfShareList.addAll(generateIBLFSharesForRetail(iblf, agencyWiseMapsWrapper.get(agencyId)));
					} else if (
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
					) {
						iblfShareList.addAll(
							generateIBLFSharesForPlatformOrHive(iblf, agencyWiseMapsWrapper.get(agencyId))
						);
					} else {
						System.debug('Invalid Agency Type');
					}
				}
			}
		}

		if (iblfShareList.size() > 0) {
			new RI_WO_IBLF().insertIBLFShareObjects(iblfShareList);
		}
	}

	private static List<Inbound_Lead_Form__Share> generateIBLFSharesForPlatformOrHive(
		Inbound_Lead_Form__c iblf,
		RI_AMSharing_Helper.MapsWrapperForAMSharing sharingMaps
	) {
		List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();
		List<Id> sharingCreatedForIds = new List<Id>();

		Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
		if (!agencyManagers.isEmpty()) {
			for (Id agencyManager : agencyManagers) {
				if (iblf.OwnerId != agencyManager) {
					iblfShares.add(getIBLFShare(iblf, agencyManager));
					sharingCreatedForIds.add(agencyManager);
				}
			}
		}

		Id producerId = sharingMaps.subProducerProducerIdMap.get(iblf.OwnerId);
		if (producerId != null && !sharingCreatedForIds.contains(producerId)) {
			iblfShares.add(getIBLFShare(iblf, producerId));
		}

		return iblfShares;
	}

	private static List<Inbound_Lead_Form__Share> generateIBLFSharesForRetail(
		Inbound_Lead_Form__c iblf,
		RI_AMSharing_Helper.MapsWrapperForAMSharing sharingMaps
	) {
		List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();

		Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
		siblingUserIds.remove(iblf.OwnerId);

		for (Id siblingUserId : siblingUserIds) {
			if (
				sharingMaps.agencyMemberRoleMap.get(siblingUserId) != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
			) {
				iblfShares.add(getIBLFShare(iblf, siblingUserId));
			}
		}
		return iblfShares;
	}

	private static Inbound_Lead_Form__Share getIBLFShare(Inbound_Lead_Form__c iblf, Id userOrGroupId) {
		return new Inbound_Lead_Form__Share(
			ParentId = iblf.Id,
			UserOrGroupId = userOrGroupId,
			AccessLevel = 'Edit',
			RowCause = 'Manual'
		);
	}

	/**
	 * Without Sharing is used because we are trying to give access
	 * of records to the User who doesn't have the access
	 */
	private without sharing class RI_WO_IBLF {
		private void insertIBLFShareObjects(List<Inbound_Lead_Form__Share> iblfShareList) {
			List<Database.SaveResult> result = Database.insert(iblfShareList, false);
		}
	}
}
