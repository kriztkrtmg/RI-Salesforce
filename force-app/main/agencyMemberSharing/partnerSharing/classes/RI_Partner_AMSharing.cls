/**
 * @description Batch class to share Partner records with Agency Members
 */
public with sharing class RI_Partner_AMSharing implements Database.Batchable<SObject> {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    private Id agencyId;
    private String agencyType;
    private RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps;

    /**
     * @description Constructor to initialize the batch
     * @param agencyId The ID of the agency to share partner records for
     */
    public RI_Partner_AMSharing(Id agencyId) {
        this.agencyId = agencyId;
        this.sharingMaps = RI_AMSharing_Utility.getSharingMaps(RI_AMSharing_Utility.getAgencyMembersOfAgency(agencyId));

        Agency__c agency = [SELECT Name, Agency_Type__c FROM Agency__c WHERE Id = :agencyId][0];
        this.agencyType = agency.Agency_Type__c;
    }

    /**
     * @description Query locator to get the partner records to share
     * @param bc The batchable context
     * @return Database.QueryLocator The query locator for the partner records to share
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(
            [
                SELECT Id, OwnerId
                FROM Partner__c
                WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
            ]
        );
    }

    /**
     * @description Execute the batch
     * @param bc The batchable context
     * @param scope The list of partner records to share
     */
    public void execute(Database.BatchableContext bc, List<Partner__c> scope) {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
        ) {
            List<Partner__Share> partnerShares = generatePartnerSharesForPlatformOrHive(scope);
            insertPartnerShares(partnerShares);
        } else if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
        ) {
            List<Partner__Share> partnerShares = generatePartnerSharesForRetail(scope);
            insertPartnerShares(partnerShares);
        } else {
            Logger.error('Invalid Agency Type - Id : ' + agencyId);
        }
    }

    /**
     * @description Generate the partner shares for platform or hive
     * @param scope The list of partner records to share
     * @return List<Partner__Share> The list of partner shares
     */
    private List<Partner__Share> generatePartnerSharesForPlatformOrHive(List<Partner__c> scope) {
        List<Partner__Share> partnerShares = new List<Partner__Share>();
        List<Id> sharingCreatedForIds = new List<Id>();

        for (Partner__c partner : scope) {
            Id partnerOwnerId = partner.OwnerId;
            Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
            if (!agencyManagers.isEmpty()) {
                for (Id agencyManager : agencyManagers) {
                    if (partnerOwnerId != agencyManager && sharingMaps.isAgencyMemberActiveUser.get(partnerOwnerId)) {
                        partnerShares.add(getPartnerShare(partner, agencyManager));
                        sharingCreatedForIds.add(agencyManager);
                    }
                }
            }

            Id producerId = sharingMaps.subProducerProducerIdMap.get(partnerOwnerId);
            if (
                producerId != null &&
                !sharingCreatedForIds.contains(producerId) &&
                sharingMaps.isAgencyMemberActiveUser.get(producerId)
            ) {
                partnerShares.add(getPartnerShare(partner, producerId));
            }
        }
        return partnerShares;
    }

    /**
     * @description Generate the partner shares for retail
     * @param scope The list of partner records to share
     * @return List<Partner__Share> The list of partner shares
     */
    private List<Partner__Share> generatePartnerSharesForRetail(List<Partner__c> scope) {
        List<Partner__Share> partnerShares = new List<Partner__Share>();

        for (Partner__c partner : scope) {
            Id partnerOwnerId = partner.OwnerId;
            Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
            siblingUserIds.remove(partnerOwnerId);

            for (Id siblingUserId : siblingUserIds) {
                if (
                    sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
                    RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
                    sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
                ) {
                    partnerShares.add(getPartnerShare(partner, siblingUserId));
                }
            }
        }
        return partnerShares;
    }

    /**
     * @description Get the partner share
     * @param partner The partner record to share
     * @param userOrGroupId The user or group ID to share with
     * @return Partner__Share The partner share
     */
    private Partner__Share getPartnerShare(Partner__c partner, Id userOrGroupId) {
        return new Partner__Share(
            ParentId = partner.Id,
            UserOrGroupId = userOrGroupId,
            AccessLevel = ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    /**
     * @description Insert the partner shares
     * @param partnerShares The list of partner shares to insert
     */
    private void insertPartnerShares(List<Partner__Share> partnerShares) {
        if (!partnerShares.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(partnerShares, false);
            logSaveResults(results);
            Logger.saveLog();
        }
    }

    /**
     * @description Log the save results
     * @param results The list of save results
     */
    private void logSaveResults(List<Database.SaveResult> results) {
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                Logger.error('Failed to save record. Errors: ' + result.getErrors());
            }
        }
    }

    /**
     * @description Finish the batch
     * @param bc The batchable context
     */
    public void finish(Database.BatchableContext bc) {
        Logger.info('RI_Partner_AMSharing Batch Completed');
        Logger.saveLog();
    }
}
