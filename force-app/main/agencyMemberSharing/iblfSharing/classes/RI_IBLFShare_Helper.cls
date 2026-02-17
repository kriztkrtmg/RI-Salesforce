/**
 * @description Helper class to share IBLF records with Agency Members
 */
public with sharing class RI_IBLFShare_Helper {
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
     * @description Method to share IBLF records with Agency Members
     * @param iblfs The list of IBLF records to share
     */
    public static void shareIBLFWithAgencyMembers(Inbound_Lead_Form__c[] iblfs) {
        try {
            Set<Id> iblfOwnerIdsSet = collectIBLFOwnerIds(iblfs);
            Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(iblfOwnerIdsSet);
            Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
            Map<Id, Agency__c> agencyInfoMap = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
            Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper = RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper(
                allAgencyIds
            );

            AgencySharingContext context = new AgencySharingContext(agencyInfoMap, agencyWiseWrapper);
            List<Inbound_Lead_Form__Share> iblfShares = processIBLFsForAgencySharing(
                iblfs,
                agencyMemberAgencyMap,
                context
            );

            if (!iblfShares.isEmpty()) {
                new RI_Without_Sharing_IBLF().insertIBLFShares(iblfShares);
            }
        } catch (Exception e) {
            Logger.error(
                'RI_IBLFShare_Helper.shareIBLFWithAgencyMembers() - Failed. IBLFs: ' +
                    iblfs.size() +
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
     * @description Collect all IBLF owner IDs
     * @param iblfs The list of IBLF records
     * @return Set<Id> Set of owner IDs
     */
    private static Set<Id> collectIBLFOwnerIds(Inbound_Lead_Form__c[] iblfs) {
        Set<Id> iblfOwnerIdsSet = new Set<Id>();
        for (Inbound_Lead_Form__c iblf : iblfs) {
            iblfOwnerIdsSet.add(iblf.OwnerId);
        }
        return iblfOwnerIdsSet;
    }

    /**
     * @description Process IBLFs and generate shares for agency members
     * @param iblfs The list of IBLF records
     * @param agencyMemberAgencyMap Map of owner IDs to agency IDs
     * @param context The agency sharing context
     * @return List<Inbound_Lead_Form__Share> List of IBLF shares to create
     */
    private static List<Inbound_Lead_Form__Share> processIBLFsForAgencySharing(
        Inbound_Lead_Form__c[] iblfs,
        Map<Id, Set<Id>> agencyMemberAgencyMap,
        AgencySharingContext context
    ) {
        List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();

        for (Inbound_Lead_Form__c iblf : iblfs) {
            if (agencyMemberAgencyMap.containsKey(iblf.OwnerId)) {
                iblfShares.addAll(processAgenciesForIBLF(iblf, agencyMemberAgencyMap.get(iblf.OwnerId), context));
            }
        }

        return iblfShares;
    }

    /**
     * @description Process all agencies for a single IBLF
     * @param iblf The IBLF record
     * @param agencyIds Set of agency IDs for the IBLF owner
     * @param context The agency sharing context
     * @return List<Inbound_Lead_Form__Share> List of IBLF shares generated
     */
    private static List<Inbound_Lead_Form__Share> processAgenciesForIBLF(
        Inbound_Lead_Form__c iblf,
        Set<Id> agencyIds,
        AgencySharingContext context
    ) {
        List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();

        for (Id agencyId : agencyIds) {
            List<Inbound_Lead_Form__Share> shares = processAgencyForIBLF(iblf, agencyId, context);
            if (shares != null) {
                iblfShares.addAll(shares);
            }
        }

        return iblfShares;
    }

    /**
     * @description Process a single agency for an IBLF and generate shares
     * @param iblf The IBLF record
     * @param agencyId The agency ID to process
     * @param context The agency sharing context
     * @return List<Inbound_Lead_Form__Share> List of IBLF shares generated, or null if validation failed
     */
    private static List<Inbound_Lead_Form__Share> processAgencyForIBLF(
        Inbound_Lead_Form__c iblf,
        Id agencyId,
        AgencySharingContext context
    ) {
        Agency__c agency = context.agencyInfoMap.get(agencyId);
        if (agency == null) {
            Logger.error('Agency not found for Agency ID: ' + agencyId + ', IBLF ID: ' + iblf.Id);
            return null;
        }

        RI_AMSharing_Utility.AMSharingMapsWrapper wrapper = context.agencyWiseWrapper.get(agencyId);
        if (wrapper == null) {
            Logger.error('Agency sharing wrapper not found for Agency ID: ' + agencyId + ', IBLF ID: ' + iblf.Id);
            return null;
        }

        return generateSharesForAgencyType(iblf, agency, agencyId, wrapper);
    }

    /**
     * @description Generate shares based on agency type
     * @param iblf The IBLF record
     * @param agency The Agency record
     * @param agencyId The agency ID
     * @param wrapper The sharing maps wrapper
     * @return List<Inbound_Lead_Form__Share> List of IBLF shares generated
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<Inbound_Lead_Form__Share> generateSharesForAgencyType(
        Inbound_Lead_Form__c iblf,
        Agency__c agency,
        Id agencyId,
        RI_AMSharing_Utility.AMSharingMapsWrapper wrapper
    ) {
        if (isRetailAgency(agency)) {
            return generateIBLFSharesForRetail(iblf, wrapper);
        }
        if (isPlatformOrHiveAgency(agency)) {
            return generateIBLFSharesForPlatformOrHive(iblf, wrapper);
        }

        Logger.error(
            'Invalid Agency Type for Agency: ' +
                agencyId +
                ', Agency Name: ' +
                agency.Name +
                ', Agency Type: ' +
                agency.Agency_Type__c +
                ', IBLF ID: ' +
                iblf.Id
        );
        return new List<Inbound_Lead_Form__Share>();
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
        List<Id> sharingCreatedForIds = new List<Id>();

        for (Id agencyManagerId : sharingMaps.agencyMembersWithManagersRoles) {
            if (iblf.OwnerId != agencyManagerId && sharingMaps.isAgencyMemberActiveUser.get(agencyManagerId) == true) {
                iblfShares.add(createIBLFShare(iblf, agencyManagerId));
                sharingCreatedForIds.add(agencyManagerId);
            }
        }

        Id producerId = sharingMaps.subProducerProducerIdMap.get(iblf.OwnerId);
        if (
            producerId != null &&
            !sharingCreatedForIds.contains(producerId) &&
            sharingMaps.isAgencyMemberActiveUser.get(producerId) == true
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
                sharingMaps.isAgencyMemberActiveUser.get(siblingUserId) == true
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
            List<Database.SaveResult> results = Database.insert(iblfShares, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    for (Database.Error err : results[i].getErrors()) {
                        Logger.error(
                            'RI_IBLFShare_Helper.insertIBLFShares() - Failed at index ' +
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
