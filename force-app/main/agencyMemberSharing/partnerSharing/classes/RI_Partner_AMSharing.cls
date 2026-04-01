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
        try {
            Logger.info('RI_Partner_AMSharing() - Initializing batch for Agency ID: ' + agencyId);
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
                'RI_Partner_AMSharing() - Initialized. Agency: ' +
                    agencies[0].Name +
                    ', Type: ' +
                    this.agencyType +
                    ', Agency Members: ' +
                    this.sharingMaps.agencyMembersOfAgency.size()
            );
        } catch (Exception e) {
            Logger.error(
                'RI_Partner_AMSharing() - Failed to initialize. Agency ID: ' +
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
     * @description Query locator to get the partner records to share
     * @param bc The batchable context
     * @return Database.QueryLocator The query locator for the partner records to share
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        try {
            Logger.info(
                'RI_Partner_AMSharing.start() - Starting batch. Job ID: ' +
                    bc.getJobId() +
                    ', Agency Type: ' +
                    agencyType
            );
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM Partner__c
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
                ]
            );
        } catch (Exception e) {
            Logger.error(
                'RI_Partner_AMSharing.start() - Failed to start batch. Error: ' +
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
     * @param scope The list of partner records to share
     */
    public void execute(Database.BatchableContext bc, List<Partner__c> scope) {
        try {
            Logger.info(
                'RI_Partner_AMSharing.execute() - Processing batch. Job ID: ' +
                    bc.getJobId() +
                    ', Partners: ' +
                    scope.size()
            );
            if (
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
            ) {
                List<Partner__Share> partnerShares = generatePartnerSharesForPlatformOrHive(scope);
                Logger.info(
                    'RI_Partner_AMSharing.execute() - Generated ' + partnerShares.size() + ' shares for Platform/Hive'
                );
                insertPartnerShares(partnerShares);
            } else if (
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
            ) {
                List<Partner__Share> partnerShares = generatePartnerSharesForRetail(scope);
                Logger.info(
                    'RI_Partner_AMSharing.execute() - Generated ' +
                        partnerShares.size() +
                        ' shares for Retail/Franchise'
                );
                insertPartnerShares(partnerShares);
            } else {
                Logger.error(
                    'RI_Partner_AMSharing.execute() - Invalid Agency Type: ' + agencyType + ', Agency ID: ' + agencyId
                );
                Logger.saveLog();
            }
        } catch (Exception e) {
            Logger.error(
                'RI_Partner_AMSharing.execute() - Failed to execute batch. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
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
                    if (
                        partnerOwnerId != agencyManager &&
                        sharingMaps.isAgencyMemberActiveUser.get(agencyManager) == true
                    ) {
                        partnerShares.add(getPartnerShare(partner, agencyManager));
                        sharingCreatedForIds.add(agencyManager);
                    }
                }
            }

            Id producerId = sharingMaps.subProducerProducerIdMap.get(partnerOwnerId);
            if (
                producerId != null &&
                !sharingCreatedForIds.contains(producerId) &&
                sharingMaps.isAgencyMemberActiveUser.get(producerId) == true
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
                    sharingMaps.isAgencyMemberActiveUser.get(siblingUserId) == true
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
                    'RI_Partner_AMSharing.logSaveResults() - Failed to insert share at index ' +
                        i +
                        '. Errors: ' +
                        String.join(errorDetails, '; ')
                );
            }
        }
        if (failureCount > 0) {
            Logger.warn(
                'RI_Partner_AMSharing.logSaveResults() - Insert results. Success: ' +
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
                'RI_Partner_AMSharing.finish() - Batch completed. Job ID: ' + bc.getJobId() + ', Agency ID: ' + agencyId
            );
            Logger.saveLog();
        } catch (Exception e) {
            Logger.error(
                'RI_Partner_AMSharing.finish() - Error during finish. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
        }
    }
}
