/**
 * @description Helper class to share Partner records with Agency Members
 */
public with sharing class RI_PartnerShare_Helper {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    /**
     * @description Wrapper class to hold agency sharing context data
     */
    private class AgencySharingContext {
        /**
         * @description The map of agency IDs and their info
         */
        Map<Id, Agency__c> agencyInfoMap;

        /**
         * @description The map of agency IDs and their sharing maps
         */
        Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper;

        /**
         * @description Constructor to initialize the context
         * @param agencyInfoMap The map of agency IDs and their info
         * @param agencyWiseWrapper The map of agency IDs and their sharing maps
         */
        AgencySharingContext(
            Map<Id, Agency__c> agencyInfoMap,
            Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper
        ) {
            this.agencyInfoMap = agencyInfoMap;
            this.agencyWiseWrapper = agencyWiseWrapper;
        }
    }

    /**
     * @description Method to share Partner records with Agency Members
     * @param partners The list of Partner records to share
     */
    public static void sharePartnersWithAgencyMembers(Partner__c[] partners) {
        try {
            Set<Id> partnerOwnerIdsSet = collectPartnerOwnerIds(partners);
            Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(partnerOwnerIdsSet);
            Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
            Map<Id, Agency__c> agencyInfoMap = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
            Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper = RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper(
                allAgencyIds
            );

            AgencySharingContext context = new AgencySharingContext(agencyInfoMap, agencyWiseWrapper);
            List<Partner__Share> partnerShares = processPartnersForAgencySharing(
                partners,
                agencyMemberAgencyMap,
                context
            );

            if (!partnerShares.isEmpty()) {
                new RI_Without_Sharing_Partner().insertPartnerShares(partnerShares);
            }
        } catch (Exception e) {
            Logger.error(
                'RI_PartnerShare_Helper.sharePartnersWithAgencyMembers() - Failed. Partners: ' +
                    partners.size() +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Collect all partner owner IDs
     * @param partners The list of Partner records
     * @return Set<Id> Set of owner IDs
     */
    private static Set<Id> collectPartnerOwnerIds(Partner__c[] partners) {
        Set<Id> partnerOwnerIdsSet = new Set<Id>();
        for (Partner__c partner : partners) {
            partnerOwnerIdsSet.add(partner.OwnerId);
        }
        return partnerOwnerIdsSet;
    }

    /**
     * @description Process partners and generate shares for agency members
     * @param partners The list of Partner records
     * @param agencyMemberAgencyMap Map of owner IDs to agency IDs
     * @param context The agency sharing context
     * @return List<Partner__Share> List of partner shares to create
     */
    private static List<Partner__Share> processPartnersForAgencySharing(
        Partner__c[] partners,
        Map<Id, Set<Id>> agencyMemberAgencyMap,
        AgencySharingContext context
    ) {
        List<Partner__Share> partnerShares = new List<Partner__Share>();

        for (Partner__c partner : partners) {
            if (agencyMemberAgencyMap.containsKey(partner.OwnerId)) {
                partnerShares.addAll(
                    processAgenciesForPartner(partner, agencyMemberAgencyMap.get(partner.OwnerId), context)
                );
            }
        }

        return partnerShares;
    }

    /**
     * @description Process all agencies for a single partner
     * @param partner The Partner record
     * @param agencyIds Set of agency IDs for the partner owner
     * @param context The agency sharing context
     * @return List<Partner__Share> List of partner shares generated
     */
    private static List<Partner__Share> processAgenciesForPartner(
        Partner__c partner,
        Set<Id> agencyIds,
        AgencySharingContext context
    ) {
        List<Partner__Share> partnerShares = new List<Partner__Share>();

        for (Id agencyId : agencyIds) {
            List<Partner__Share> shares = processAgencyForPartner(partner, agencyId, context);
            if (shares != null) {
                partnerShares.addAll(shares);
            }
        }

        return partnerShares;
    }

    /**
     * @description Process a single agency for a partner and generate shares
     * @param partner The Partner record
     * @param agencyId The agency ID to process
     * @param context The agency sharing context
     * @return List<Partner__Share> List of partner shares generated, or null if validation failed
     */
    private static List<Partner__Share> processAgencyForPartner(
        Partner__c partner,
        Id agencyId,
        AgencySharingContext context
    ) {
        Agency__c agency = context.agencyInfoMap.get(agencyId);
        if (agency == null) {
            Logger.error('Agency not found for Agency ID: ' + agencyId + ', Partner ID: ' + partner.Id);
            return null;
        }

        RI_AMSharing_Utility.AMSharingMapsWrapper wrapper = context.agencyWiseWrapper.get(agencyId);
        if (wrapper == null) {
            Logger.error('Agency sharing wrapper not found for Agency ID: ' + agencyId + ', Partner ID: ' + partner.Id);
            return null;
        }

        return generateSharesForAgencyType(partner, agency, agencyId, wrapper);
    }

    /**
     * @description Generate shares based on agency type
     * @param partner The Partner record
     * @param agency The Agency record
     * @param agencyId The agency ID
     * @param wrapper The sharing maps wrapper
     * @return List<Partner__Share> List of partner shares generated
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<Partner__Share> generateSharesForAgencyType(
        Partner__c partner,
        Agency__c agency,
        Id agencyId,
        RI_AMSharing_Utility.AMSharingMapsWrapper wrapper
    ) {
        if (isRetailAgency(agency)) {
            return generatePartnerSharesForRetail(partner, wrapper);
        }
        if (isPlatformOrHiveAgency(agency)) {
            return generatePartnerSharesForPlatformOrHive(partner, wrapper);
        }

        Logger.error(
            'Invalid Agency Type for Agency: ' +
                agencyId +
                ', Agency Name: ' +
                agency.Name +
                ', Agency Type: ' +
                agency.Agency_Type__c +
                ', Partner ID: ' +
                partner.Id
        );
        return new List<Partner__Share>();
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
     * @description Generate the partner shares for platform or hive
     * @param partner The partner record to share
     * @param sharingMaps The sharing maps
     * @return List<Partner__Share> The list of partner shares
     */
    private static List<Partner__Share> generatePartnerSharesForPlatformOrHive(
        Partner__c partner,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<Partner__Share> partnerShares = new List<Partner__Share>();
        List<Id> sharingCreatedForIds = new List<Id>();

        for (Id agencyManagerId : sharingMaps.agencyMembersWithManagersRoles) {
            if (
                partner.OwnerId != agencyManagerId &&
                sharingMaps.isAgencyMemberActiveUser.get(agencyManagerId) == true
            ) {
                partnerShares.add(createPartnerShare(partner, agencyManagerId));
                sharingCreatedForIds.add(agencyManagerId);
            }
        }

        Id producerId = sharingMaps.subProducerProducerIdMap.get(partner.OwnerId);
        if (
            producerId != null &&
            !sharingCreatedForIds.contains(producerId) &&
            sharingMaps.isAgencyMemberActiveUser.get(producerId) == true
        ) {
            partnerShares.add(createPartnerShare(partner, producerId));
        }

        return partnerShares;
    }

    /**
     * @description Generate the partner shares for retail
     * @param partner The partner record to share
     * @param sharingMaps The sharing maps
     * @return List<Partner__Share> The list of partner shares
     */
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
                sharingMaps.isAgencyMemberActiveUser.get(siblingUserId) == true
            ) {
                partnerShares.add(createPartnerShare(partner, siblingUserId));
            }
        }
        return partnerShares;
    }

    /**
     * @description Create a partner share
     * @param partner The partner record to share
     * @param userOrGroupId The user or group ID to share with
     * @return Partner__Share The partner share
     */
    private static Partner__Share createPartnerShare(Partner__c partner, Id userOrGroupId) {
        return new Partner__Share(
            ParentId = partner.Id,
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
    private without sharing class RI_Without_Sharing_Partner {
        /**
         * @description Insert the partner shares
         * @param partnerShares The list of partner shares to insert
         */
        private void insertPartnerShares(List<Partner__Share> partnerShares) {
            List<Database.SaveResult> results = Database.insert(partnerShares, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    for (Database.Error err : results[i].getErrors()) {
                        Logger.error(
                            'RI_PartnerShare_Helper.insertPartnerShares() - Failed at index ' +
                                i +
                                ': [' +
                                err.getStatusCode() +
                                '] ' +
                                err.getMessage()
                        );
                    }
                }
            }
            Logger.saveLog();
        }
    }
}
