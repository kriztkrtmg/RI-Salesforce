/**
 * @description Batch class to share Inbound Lead Forms with Agency Members
 */
public with sharing class RI_IBLF_AMSharing implements Database.Batchable<SObject> {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    private Id agencyId;
    private String agencyType;
    private RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps;

    /**
     * @description Constructor to initialize the batch
     * @param agencyId The ID of the agency to share inbound lead forms for
     */
    public RI_IBLF_AMSharing(Id agencyId) {
        try {
            Logger.info('RI_IBLF_AMSharing() - Initializing batch for Agency ID: ' + agencyId);
            this.agencyId = agencyId;
            this.sharingMaps = RI_AMSharing_Utility.getSharingMaps(
                RI_AMSharing_Utility.getAgencyMembersOfAgency(agencyId)
            );

            List<Agency__c> agencies = [SELECT Name, Agency_Type__c FROM Agency__c WHERE Id = :agencyId LIMIT 1];
            if (agencies.isEmpty()) {
                throw new IllegalArgumentException('Agency not found for ID: ' + agencyId);
            }
            this.agencyType = agencies[0].Agency_Type__c;
            Logger.info(
                'RI_IBLF_AMSharing() - Initialized. Agency: ' +
                    agencies[0].Name +
                    ', Type: ' +
                    this.agencyType +
                    ', Agency Members: ' +
                    this.sharingMaps.agencyMembersOfAgency.size()
            );
        } catch (Exception e) {
            Logger.error(
                'RI_IBLF_AMSharing() - Failed to initialize. Agency ID: ' +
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
     * @description Query locator to get the inbound lead forms to share
     * @param bc The batchable context
     * @return Database.QueryLocator The query locator for the inbound lead forms to share
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        try {
            Logger.info(
                'RI_IBLF_AMSharing.start() - Starting batch. Job ID: ' + bc.getJobId() + ', Agency Type: ' + agencyType
            );
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM Inbound_Lead_Form__c
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
                ]
            );
        } catch (Exception e) {
            Logger.error(
                'RI_IBLF_AMSharing.start() - Failed to start batch. Error: ' +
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
     * @param scope The list of inbound lead forms to share
     */
    public void execute(Database.BatchableContext bc, List<Inbound_Lead_Form__c> scope) {
        try {
            Logger.info(
                'RI_IBLF_AMSharing.execute() - Processing batch. Job ID: ' + bc.getJobId() + ', IBLFs: ' + scope.size()
            );
            if (
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
            ) {
                List<Inbound_Lead_Form__Share> iblfShares = generateIBLFSharesForPlatformOrHive(scope);
                Logger.info(
                    'RI_IBLF_AMSharing.execute() - Generated ' + iblfShares.size() + ' shares for Platform/Hive'
                );
                insertIBLFShares(iblfShares);
            } else if (
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
            ) {
                List<Inbound_Lead_Form__Share> iblfShares = generateIBLFSharesForRetail(scope);
                Logger.info(
                    'RI_IBLF_AMSharing.execute() - Generated ' + iblfShares.size() + ' shares for Retail/Franchise'
                );
                insertIBLFShares(iblfShares);
            } else {
                Logger.error(
                    'RI_IBLF_AMSharing.execute() - Invalid Agency Type: ' + agencyType + ', Agency ID: ' + agencyId
                );
                Logger.saveLog();
            }
        } catch (Exception e) {
            Logger.error(
                'RI_IBLF_AMSharing.execute() - Failed to execute batch. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Generate the inbound lead form shares for platform or hive
     * @param scope The list of inbound lead forms to share
     * @return List<Inbound_Lead_Form__Share> The list of inbound lead form shares
     */
    private List<Inbound_Lead_Form__Share> generateIBLFSharesForPlatformOrHive(List<Inbound_Lead_Form__c> scope) {
        List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();
        List<Id> sharingCreatedForIds = new List<Id>();

        for (Inbound_Lead_Form__c iblf : scope) {
            Id iblfOwnerId = iblf.OwnerId;
            Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
            if (!agencyManagers.isEmpty()) {
                for (Id agencyManager : agencyManagers) {
                    if (
                        iblfOwnerId != agencyManager &&
                        sharingMaps.isAgencyMemberActiveUser.get(agencyManager) == true
                    ) {
                        iblfShares.add(getIBLFShare(iblf, agencyManager));
                        sharingCreatedForIds.add(agencyManager);
                    }
                }
            }

            Id producerId = sharingMaps.subProducerProducerIdMap.get(iblfOwnerId);
            if (
                producerId != null &&
                !sharingCreatedForIds.contains(producerId) &&
                sharingMaps.isAgencyMemberActiveUser.get(producerId) == true
            ) {
                iblfShares.add(getIBLFShare(iblf, producerId));
            }
        }
        return iblfShares;
    }

    /**
     * @description Generate the inbound lead form shares for retail
     * @param scope The list of inbound lead forms to share
     * @return List<Inbound_Lead_Form__Share> The list of inbound lead form shares
     */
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
                    sharingMaps.isAgencyMemberActiveUser.get(siblingUserId) == true
                ) {
                    iblfShares.add(getIBLFShare(iblf, siblingUserId));
                }
            }
        }
        return iblfShares;
    }

    /**
     * @description Get the inbound lead form share
     * @param iblf The inbound lead form to share
     * @param userOrGroupId The user or group ID to share with
     * @return Inbound_Lead_Form__Share The inbound lead form share
     */
    private Inbound_Lead_Form__Share getIBLFShare(Inbound_Lead_Form__c iblf, Id userOrGroupId) {
        return new Inbound_Lead_Form__Share(
            ParentId = iblf.Id,
            UserOrGroupId = userOrGroupId,
            AccessLevel = ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    /**
     * @description Insert the inbound lead form shares
     * @param iblfShares The list of inbound lead form shares to insert
     */
    private void insertIBLFShares(List<Inbound_Lead_Form__Share> iblfShares) {
        if (!iblfShares.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(iblfShares, false);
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
                    'RI_IBLF_AMSharing.logSaveResults() - Failed to insert share at index ' +
                        i +
                        '. Errors: ' +
                        String.join(errorDetails, '; ')
                );
            }
        }
        if (failureCount > 0) {
            Logger.warn(
                'RI_IBLF_AMSharing.logSaveResults() - Insert results. Success: ' +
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
                'RI_IBLF_AMSharing.finish() - Batch completed. Job ID: ' + bc.getJobId() + ', Agency ID: ' + agencyId
            );
            Logger.saveLog();
        } catch (Exception e) {
            Logger.error(
                'RI_IBLF_AMSharing.finish() - Error during finish. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
        }
    }
}
