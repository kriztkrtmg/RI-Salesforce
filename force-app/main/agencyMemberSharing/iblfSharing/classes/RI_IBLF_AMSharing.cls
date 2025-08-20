public with sharing class RI_IBLF_AMSharing implements Database.Batchable<SObject> {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    private Id agencyId;
    private String agencyType;
    private RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps;

    public RI_IBLF_AMSharing(Id agencyId) {
        this.agencyId = agencyId;
        this.sharingMaps = RI_AMSharing_Utility.getSharingMaps(RI_AMSharing_Utility.getAgencyMembersOfAgency(agencyId));

        Agency__c agency = [SELECT Name, Agency_Type__c FROM Agency__c WHERE Id = :agencyId][0];
        this.agencyType = agency.Agency_Type__c;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(
            [
                SELECT Id, OwnerId
                FROM Inbound_Lead_Form__c
                WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
            ]
        );
    }

    public void execute(Database.BatchableContext bc, List<Inbound_Lead_Form__c> scope) {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
        ) {
            List<Inbound_Lead_Form__Share> iblfShares = generateIBLFSharesForPlatformOrHive(scope);
            insertIBLFShares(iblfShares);
        } else if (agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL) {
            List<Inbound_Lead_Form__Share> iblfShares = generateIBLFSharesForRetail(scope);
            insertIBLFShares(iblfShares);
        } else {
            Logger.error('Invalid Agency Type - Id : ' + agencyId);
        }
    }

    private List<Inbound_Lead_Form__Share> generateIBLFSharesForPlatformOrHive(List<Inbound_Lead_Form__c> scope) {
        List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();
        List<Id> sharingCreatedForIds = new List<Id>();

        for (Inbound_Lead_Form__c iblf : scope) {
            Id iblfOwnerId = iblf.OwnerId;
            Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
            if (!agencyManagers.isEmpty()) {
                for (Id agencyManager : agencyManagers) {
                    if (iblfOwnerId != agencyManager && sharingMaps.isAgencyMemberActiveUser.get(iblfOwnerId)) {
                        iblfShares.add(getIBLFShare(iblf, agencyManager));
                        sharingCreatedForIds.add(agencyManager);
                    }
                }
            }

            Id producerId = sharingMaps.subProducerProducerIdMap.get(iblfOwnerId);
            if (
                producerId != null &&
                !sharingCreatedForIds.contains(producerId) &&
                sharingMaps.isAgencyMemberActiveUser.get(producerId)
            ) {
                iblfShares.add(getIBLFShare(iblf, producerId));
            }
        }
        return iblfShares;
    }

    private List<Inbound_Lead_Form__Share> generateIBLFSharesForRetail(List<Inbound_Lead_Form__c> scope) {
        List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();

        for (Inbound_Lead_Form__c iblf : scope) {
            Id iblfOwnerId = iblf.OwnerId;
            Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
            siblingUserIds.remove(iblfOwnerId);

            for (Id siblingUserId : siblingUserIds) {
                if (
                    sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
                    RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
                    sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
                ) {
                    iblfShares.add(getIBLFShare(iblf, siblingUserId));
                }
            }
        }
        return iblfShares;
    }

    private Inbound_Lead_Form__Share getIBLFShare(Inbound_Lead_Form__c iblf, Id userOrGroupId) {
        return new Inbound_Lead_Form__Share(
            ParentId = iblf.Id,
            UserOrGroupId = userOrGroupId,
            AccessLevel = ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    private void insertIBLFShares(List<Inbound_Lead_Form__Share> iblfShares) {
        if (!iblfShares.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(iblfShares, false);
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
        Logger.info('RI_IBLF_AMSharing Batch Completed');
        Logger.saveLog();
    }
}
