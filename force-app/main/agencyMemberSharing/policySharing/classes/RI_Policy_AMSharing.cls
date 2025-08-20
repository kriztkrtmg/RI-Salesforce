/**
 * @description Batch class to share Policy records with Agency Members
 */
public with sharing class RI_Policy_AMSharing implements Database.Batchable<SObject> {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    private Id agencyId;
    private String agencyType;
    private String agencyName;
    private RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps;

    /**
     * @description Constructor to initialize the batch
     * @param agencyId The ID of the agency to share policy records for
     */
    public RI_Policy_AMSharing(Id agencyId) {
        this.agencyId = agencyId;
        this.sharingMaps = RI_AMSharing_Utility.getSharingMaps(RI_AMSharing_Utility.getAgencyMembersOfAgency(agencyId));

        Agency__c agency = [SELECT Name, Agency_Type__c FROM Agency__c WHERE Id = :agencyId][0];
        this.agencyType = agency.Agency_Type__c;
        this.agencyName = agency.Name;
    }

    /**
     * @description Query locator to get the policy records to share
     * @param bc The batchable context
     * @return Database.QueryLocator The query locator for the policy records to share
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
        ) {
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM VRNA__Policy__c
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND VRNA__Branch__c = :agencyName
                ]
            );
        } else {
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM VRNA__Policy__c
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND VRNA__Branch__c = 'Platform'
                ]
            );
        }
    }

    /**
     * @description Execute the batch
     * @param bc The batchable context
     * @param scope The list of policy records to share
     */
    public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope) {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
        ) {
            List<VRNA__Policy__Share> policyShares = generatePolicySharesForPlatformOrHive(scope);
            insertPolicyShares(policyShares);
        } else if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
        ) {
            List<VRNA__Policy__Share> policyShares = generatePolicySharesForRetail(scope);
            insertPolicyShares(policyShares);
        } else {
            Logger.error('Invalid Agency Type - Id : ' + agencyId);
        }
    }

    /**
     * @description Generate the policy shares for platform or hive
     * @param scope The list of policy records to share
     * @return List<VRNA__Policy__Share> The list of policy shares
     */
    private List<VRNA__Policy__Share> generatePolicySharesForPlatformOrHive(List<VRNA__Policy__c> scope) {
        List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();
        List<Id> sharingCreatedForIds = new List<Id>();

        for (VRNA__Policy__c policy : scope) {
            Id policyOwnerId = policy.OwnerId;
            Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
            if (!agencyManagers.isEmpty()) {
                for (Id agencyManager : agencyManagers) {
                    if (policyOwnerId != agencyManager && sharingMaps.isAgencyMemberActiveUser.get(policyOwnerId)) {
                        policyShares.add(getPolicyShare(policy, agencyManager));
                        sharingCreatedForIds.add(agencyManager);
                    }
                }
            }

            Id producerId = sharingMaps.subProducerProducerIdMap.get(policyOwnerId);
            if (
                producerId != null &&
                !sharingCreatedForIds.contains(producerId) &&
                sharingMaps.isAgencyMemberActiveUser.get(producerId)
            ) {
                policyShares.add(getPolicyShare(policy, producerId));
            }
        }
        return policyShares;
    }

    /**
     * @description Generate the policy shares for retail
     * @param scope The list of policy records to share
     * @return List<VRNA__Policy__Share> The list of policy shares
     */
    private List<VRNA__Policy__Share> generatePolicySharesForRetail(List<VRNA__Policy__c> scope) {
        List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

        for (VRNA__Policy__c policy : scope) {
            Id policyOwnerId = policy.OwnerId;
            Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
            siblingUserIds.remove(policyOwnerId);

            for (Id siblingUserId : siblingUserIds) {
                if (
                    sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
                    RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
                    sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
                ) {
                    policyShares.add(getPolicyShare(policy, siblingUserId));
                }
            }
        }
        return policyShares;
    }

    /**
     * @description Get the policy share
     * @param policy The policy record to share
     * @param userOrGroupId The user or group ID to share with
     * @return VRNA__Policy__Share The policy share
     */
    private VRNA__Policy__Share getPolicyShare(VRNA__Policy__c policy, Id userOrGroupId) {
        return new VRNA__Policy__Share(
            ParentId = policy.Id,
            UserOrGroupId = userOrGroupId,
            AccessLevel = ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    /**
     * @description Insert the policy shares
     * @param policyShares The list of policy shares to insert
     */
    private void insertPolicyShares(List<VRNA__Policy__Share> policyShares) {
        if (!policyShares.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(policyShares, false);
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
        Logger.info('RI_Policy_AMSharing Batch Completed');
        Logger.saveLog();
    }
}
