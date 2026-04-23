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
        try {
            Logger.info('RI_Policy_AMSharing() - Initializing batch for Agency ID: ' + agencyId);
            this.agencyId = agencyId;
            this.sharingMaps = RI_AMSharing_Utility.getSharingMaps(
                RI_AMSharing_Utility.getAgencyMembersOfAgency(agencyId)
            );

            List<Agency__c> agencies = [SELECT Name, Agency_Type__c FROM Agency__c WHERE Id = :agencyId LIMIT 1];
            if (agencies.isEmpty()) {
                throw new IllegalArgumentException('Agency not found for ID: ' + agencyId);
            }
            this.agencyType = agencies[0].Agency_Type__c;
            this.agencyName = agencies[0].Name;
            Logger.info(
                'RI_Policy_AMSharing() - Initialized. Agency: ' +
                    this.agencyName +
                    ', Type: ' +
                    this.agencyType +
                    ', Agency Members: ' +
                    this.sharingMaps.agencyMembersOfAgency.size()
            );
        } catch (Exception e) {
            Logger.error(
                'RI_Policy_AMSharing() - Failed to initialize. Agency ID: ' +
                    agencyId +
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
     * @description Query locator to get the policy records to share
     * @param bc The batchable context
     * @return Database.QueryLocator The query locator for the policy records to share
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        try {
            Logger.info(
                'RI_Policy_AMSharing.start() - Starting batch. Job ID: ' +
                    bc.getJobId() +
                    ', Agency: ' +
                    agencyName +
                    ', Type: ' +
                    agencyType
            );
            Database.QueryLocator locator;
            if (
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
            ) {
                locator = Database.getQueryLocator(
                    [
                        SELECT Id, OwnerId
                        FROM VRNA__Policy__c
                        WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND VRNA__Branch__c = :agencyName
                    ]
                );
            } else {
                locator = Database.getQueryLocator(
                    [
                        SELECT Id, OwnerId
                        FROM VRNA__Policy__c
                        WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND VRNA__Agency__c = 'Renegade Insurance LLC'
                    ]
                );
            }
            return locator;
        } catch (Exception e) {
            Logger.error(
                'RI_Policy_AMSharing.start() - Failed to start batch. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Execute the batch
     * @param bc The batchable context
     * @param scope The list of policy records to share
     */
    public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope) {
        try {
            Logger.info(
                'RI_Policy_AMSharing.execute() - Processing batch. Job ID: ' +
                    bc.getJobId() +
                    ', Policies: ' +
                    scope.size()
            );
            if (
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
            ) {
                List<VRNA__Policy__Share> policyShares = generatePolicySharesForPlatformOrHive(scope);
                Logger.info(
                    'RI_Policy_AMSharing.execute() - Generated ' + policyShares.size() + ' shares for Platform/Hive'
                );
                insertPolicyShares(policyShares);
            } else if (
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
            ) {
                List<VRNA__Policy__Share> policyShares = generatePolicySharesForRetail(scope);
                Logger.info(
                    'RI_Policy_AMSharing.execute() - Generated ' + policyShares.size() + ' shares for Retail/Franchise'
                );
                insertPolicyShares(policyShares);
            } else {
                Logger.error(
                    'RI_Policy_AMSharing.execute() - Invalid Agency Type: ' + agencyType + ', Agency ID: ' + agencyId
                );
                Logger.saveLog();
            }
        } catch (Exception e) {
            Logger.error(
                'RI_Policy_AMSharing.execute() - Failed to execute batch. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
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
                    if (
                        policyOwnerId != agencyManager &&
                        sharingMaps.isAgencyMemberActiveUser.get(agencyManager) == true
                    ) {
                        policyShares.add(getPolicyShare(policy, agencyManager));
                        sharingCreatedForIds.add(agencyManager);
                    }
                }
            }

            Id producerId = sharingMaps.subProducerProducerIdMap.get(policyOwnerId);
            if (
                producerId != null &&
                !sharingCreatedForIds.contains(producerId) &&
                sharingMaps.isAgencyMemberActiveUser.get(producerId) == true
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
                    sharingMaps.isAgencyMemberActiveUser.get(siblingUserId) == true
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
        Integer successCount = 0;
        Integer failureCount = 0;
        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult result = results[i];
            if (result.isSuccess()) {
                successCount++;
            } else {
                failureCount++;
                List<String> errorDetails = new List<String>();
                for (Database.Error err : result.getErrors()) {
                    errorDetails.add(
                        '[' +
                            err.getStatusCode() +
                            '] ' +
                            err.getMessage() +
                            ' (Fields: ' +
                            String.join(err.getFields(), ', ') +
                            ')'
                    );
                }
                Logger.error(
                    'RI_Policy_AMSharing.logSaveResults() - Failed to insert share at index ' +
                        i +
                        '. Errors: ' +
                        String.join(errorDetails, '; ')
                );
            }
        }
        if (failureCount > 0) {
            Logger.warn(
                'RI_Policy_AMSharing.logSaveResults() - Insert results. Success: ' +
                    successCount +
                    ', Failed: ' +
                    failureCount
            );
        }
    }

    /**
     * @description Finish the batch
     * @param bc The batchable context
     */
    public void finish(Database.BatchableContext bc) {
        try {
            Logger.info(
                'RI_Policy_AMSharing.finish() - Batch completed. Job ID: ' + bc.getJobId() + ', Agency ID: ' + agencyId
            );
            Logger.saveLog();
        } catch (Exception e) {
            Logger.error(
                'RI_Policy_AMSharing.finish() - Error during finish. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
        }
    }
}
