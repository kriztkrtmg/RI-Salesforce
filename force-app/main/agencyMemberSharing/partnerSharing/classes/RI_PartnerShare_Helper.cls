public with sharing class RI_PartnerShare_Helper {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    /**
     * Method to share Partner records with Agency Members
     */
    public static void sharePartnersWithAgencyMembers(Partner__c[] partners) {
        // Listing out all the partner's owner Ids
        Set<Id> partnerOwnerIdsSet = new Set<Id>();
        for (Partner__c partner : partners) {
            partnerOwnerIdsSet.add(partner.OwnerId);
        }

        Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(partnerOwnerIdsSet);
        Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
        Map<Id, Agency__c> agencyInfoMap = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
        Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper = RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper(
            allAgencyIds
        );

        List<Partner__Share> partnerShares = new List<Partner__Share>();

        for (Partner__c partner : partners) {
            if (agencyMemberAgencyMap.containsKey(partner.OwnerId)) {
                for (Id agencyId : agencyMemberAgencyMap.get(partner.OwnerId)) {
                    Agency__c agency = agencyInfoMap.get(agencyId);
                    RI_AMSharing_Utility.AMSharingMapsWrapper wrapper = agencyWiseWrapper.get(agencyId);

                    if (isRetailAgency(agency)) {
                        partnerShares.addAll(generatePartnerSharesForRetail(partner, wrapper));
                    } else if (isPlatformOrHiveAgency(agency)) {
                        partnerShares.addAll(generatePartnerSharesForPlatformOrHive(partner, wrapper));
                    } else {
                        Logger.error('Invalid Agency Type for Agency: ' + agencyId);
                    }
                }
            }
        }

        if (!partnerShares.isEmpty()) {
            new RI_Without_Sharing_Partner().insertPartnerShares(partnerShares);
        }
    }

    private static Boolean isRetailAgency(Agency__c agency) {
        return agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL;
    }

    private static Boolean isPlatformOrHiveAgency(Agency__c agency) {
        return (agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
        agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM);
    }

    private static List<Partner__Share> generatePartnerSharesForPlatformOrHive(
        Partner__c partner,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<Partner__Share> partnerShares = new List<Partner__Share>();
        Set<Id> sharingCreatedForIds = new Set<Id>();

        for (Id agencyManagerId : sharingMaps.agencyMembersWithManagersRoles) {
            if (partner.OwnerId != agencyManagerId && sharingMaps.isAgencyMemberActiveUser.get(agencyManagerId)) {
                partnerShares.add(createPartnerShare(partner, agencyManagerId));
                sharingCreatedForIds.add(agencyManagerId);
            }
        }

        Id producerId = sharingMaps.subProducerProducerIdMap.get(partner.OwnerId);
        if (
            producerId != null &&
            !sharingCreatedForIds.contains(producerId) &&
            sharingMaps.isAgencyMemberActiveUser.get(producerId)
        ) {
            partnerShares.add(createPartnerShare(partner, producerId));
        }

        return partnerShares;
    }

    private static List<Partner__Share> generatePartnerSharesForRetail(
        Partner__c partner,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<Partner__Share> partnerShares = new List<Partner__Share>();

        for (Id siblingUserId : sharingMaps.agencyMembersOfAgency) {
            if (
                siblingUserId != partner.OwnerId &&
                sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
                RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
                sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
            ) {
                partnerShares.add(createPartnerShare(partner, siblingUserId));
            }
        }
        return partnerShares;
    }

    private static Partner__Share createPartnerShare(Partner__c partner, Id userOrGroupId) {
        return new Partner__Share(
            ParentId = partner.Id,
            UserOrGroupId = userOrGroupId,
            AccessLevel = ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    /**
     * Without Sharing is used because we are trying to give access
     * of records to the User who doesn't have the access
     */
    private without sharing class RI_Without_Sharing_Partner {
        private void insertPartnerShares(List<Partner__Share> partnerShares) {
            List<Database.SaveResult> result = Database.insert(partnerShares, false);
        }
    }
}
