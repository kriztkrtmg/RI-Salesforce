public with sharing class RI_Partner_AMSharing implements Database.Batchable<SObject> {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    private Id agencyId;
    private String agencyType;
    private RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps;

    public RI_Partner_AMSharing(Id agencyId) {
        this.agencyId = agencyId;
        this.sharingMaps = RI_AMSharing_Utility.getSharingMaps(RI_AMSharing_Utility.getAgencyMembersOfAgency(agencyId));

        Agency__c agency = [SELECT Name, Agency_Type__c FROM Agency__c WHERE Id = :agencyId][0];
        this.agencyType = agency.Agency_Type__c;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(
            [
                SELECT Id, OwnerId
                FROM Partner__c
                WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
            ]
        );
    }

    public void execute(Database.BatchableContext bc, List<Partner__c> scope) {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
        ) {
            List<Partner__Share> partnerShares = generatePartnerSharesForPlatformOrHive(scope);
            insertPartnerShares(partnerShares);
        } else if (agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL) {
            List<Partner__Share> partnerShares = generatePartnerSharesForRetail(scope);
            insertPartnerShares(partnerShares);
        } else {
            Logger.error('Invalid Agency Type - Id : ' + agencyId);
        }
    }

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

    private Partner__Share getPartnerShare(Partner__c partner, Id userOrGroupId) {
        return new Partner__Share(
            ParentId = partner.Id,
            UserOrGroupId = userOrGroupId,
            AccessLevel = ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    private void insertPartnerShares(List<Partner__Share> partnerShares) {
        if (!partnerShares.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(partnerShares, false);
            logSaveResults(results);
            Logger.saveLog();
        }
    }

    private void logSaveResults(List<Database.SaveResult> results) {
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                Logger.error('Failed to save record. Errors: ' + result.getErrors());
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        Logger.info('RI_Partner_AMSharing Batch Completed');
        Logger.saveLog();
    }
}
