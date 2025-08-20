/**
 * @description Helper class to share IBLF records with Agency Members
 */
public with sharing class RI_IBLFShare_Helper {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    /**
     * @description Method to share IBLF records with Agency Members
     * @param iblfs The list of IBLF records to share
     */
    public static void shareIBLFWithAgencyMembers(Inbound_Lead_Form__c[] iblfs) {
        // Listing out all the IBLF's owner Ids
        Set<Id> iblfOwnerIdsSet = new Set<Id>();
        for (Inbound_Lead_Form__c iblf : iblfs) {
            iblfOwnerIdsSet.add(iblf.OwnerId);
        }

        Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(iblfOwnerIdsSet);
        Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
        Map<Id, Agency__c> agencyInfoMap = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
        Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper = RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper(
            allAgencyIds
        );

        List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();

        for (Inbound_Lead_Form__c iblf : iblfs) {
            if (agencyMemberAgencyMap.containsKey(iblf.OwnerId)) {
                for (Id agencyId : agencyMemberAgencyMap.get(iblf.OwnerId)) {
                    Agency__c agency = agencyInfoMap.get(agencyId);
                    RI_AMSharing_Utility.AMSharingMapsWrapper wrapper = agencyWiseWrapper.get(agencyId);

                    if (isRetailAgency(agency)) {
                        iblfShares.addAll(generateIBLFSharesForRetail(iblf, wrapper));
                    } else if (isPlatformOrHiveAgency(agency)) {
                        iblfShares.addAll(generateIBLFSharesForPlatformOrHive(iblf, wrapper));
                    } else {
                        Logger.error('Invalid Agency Type for Agency: ' + agencyId);
                    }
                }
            }
        }

        if (!iblfShares.isEmpty()) {
            new RI_Without_Sharing_IBLF().insertIBLFShares(iblfShares);
        }
    }

    /**
     * @description Check if the agency is a retail agency or franchise
     * @param agency The agency to check
     * @return Boolean True if the agency is a retail agency or franchise, false otherwise
     */
    private static Boolean isRetailAgency(Agency__c agency) {
        return agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE;
    }

    /**
     * @description Check if the agency is a platform or hive agency
     * @param agency The agency to check
     * @return Boolean True if the agency is a platform or hive agency, false otherwise
     */
    private static Boolean isPlatformOrHiveAgency(Agency__c agency) {
        return (agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
        agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM);
    }

    /**
     * @description Generate the IBLF shares for platform or hive
     * @param iblf The IBLF record to share
     * @param sharingMaps The sharing maps
     * @return List<Inbound_Lead_Form__Share> The list of IBLF shares
     */
    private static List<Inbound_Lead_Form__Share> generateIBLFSharesForPlatformOrHive(
        Inbound_Lead_Form__c iblf,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();
        Set<Id> sharingCreatedForIds = new Set<Id>();

        for (Id agencyManagerId : sharingMaps.agencyMembersWithManagersRoles) {
            if (iblf.OwnerId != agencyManagerId && sharingMaps.isAgencyMemberActiveUser.get(agencyManagerId)) {
                iblfShares.add(createIBLFShare(iblf, agencyManagerId));
                sharingCreatedForIds.add(agencyManagerId);
            }
        }

        Id producerId = sharingMaps.subProducerProducerIdMap.get(iblf.OwnerId);
        if (
            producerId != null &&
            !sharingCreatedForIds.contains(producerId) &&
            sharingMaps.isAgencyMemberActiveUser.get(producerId)
        ) {
            iblfShares.add(createIBLFShare(iblf, producerId));
        }

        return iblfShares;
    }

    /**
     * @description Generate the IBLF shares for retail
     * @param iblf The IBLF record to share
     * @param sharingMaps The sharing maps
     * @return List<Inbound_Lead_Form__Share> The list of IBLF shares
     */
    private static List<Inbound_Lead_Form__Share> generateIBLFSharesForRetail(
        Inbound_Lead_Form__c iblf,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();

        for (Id siblingUserId : sharingMaps.agencyMembersOfAgency) {
            if (
                siblingUserId != iblf.OwnerId &&
                sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
                RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
                sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
            ) {
                iblfShares.add(createIBLFShare(iblf, siblingUserId));
            }
        }
        return iblfShares;
    }

    /**
     * @description Create an IBLF share
     * @param iblf The IBLF record to share
     * @param userOrGroupId The user or group ID to share with
     * @return Inbound_Lead_Form__Share The IBLF share
     */
    private static Inbound_Lead_Form__Share createIBLFShare(Inbound_Lead_Form__c iblf, Id userOrGroupId) {
        return new Inbound_Lead_Form__Share(
            ParentId = iblf.Id,
            UserOrGroupId = userOrGroupId,
            AccessLevel = ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    /**
     * @description Without Sharing is used because we are trying to give access
     * of records to the User who doesn't have the access
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private without sharing class RI_Without_Sharing_IBLF {
        /**
         * @description Insert the IBLF shares
         * @param iblfShares The list of IBLF shares to insert
         */
        private void insertIBLFShares(List<Inbound_Lead_Form__Share> iblfShares) {
            Database.insert(iblfShares, false);
        }
    }
}
