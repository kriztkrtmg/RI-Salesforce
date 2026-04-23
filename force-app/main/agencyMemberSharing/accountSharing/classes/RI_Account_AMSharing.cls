/**
 * @description Batch class to share Accounts with Agency Members
 */
public with sharing class RI_Account_AMSharing implements Database.Batchable<SObject> {
    private static final String ACCOUNT_ACCESS_LEVEL = 'Edit';
    private static final String OPPORTUNITY_ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    private Id agencyId;
    private String agencyType;
    private String agencyName;
    private RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps;

    /**
     * @description Constructor to initialize the batch
     * @param agencyId The ID of the agency to share accounts for
     */
    public RI_Account_AMSharing(Id agencyId) {
        try {
            Logger.info('RI_Account_AMSharing() - Initializing batch for Agency ID: ' + agencyId);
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
                'RI_Account_AMSharing() - Initialized. Agency: ' +
                    this.agencyName +
                    ', Type: ' +
                    this.agencyType +
                    ', Agency Members: ' +
                    this.sharingMaps.agencyMembersOfAgency.size()
            );
        } catch (Exception e) {
            Logger.error(
                'RI_Account_AMSharing() - Failed to initialize. Agency ID: ' +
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
     * @description Query locator to get the accounts to share
     * @param bc The batchable context
     * @return Database.QueryLocator The query locator for the accounts to share
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        try {
            Logger.info(
                'RI_Account_AMSharing.start() - Starting batch. Job ID: ' +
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
                        FROM Account
                        WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND Branch__c = :agencyName
                    ]
                );
            } else {
                locator = Database.getQueryLocator(
                    [
                        SELECT Id, OwnerId
                        FROM Account
                        WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND Agency__c = 'Renegade Insurance LLC'
                    ]
                );
            }
            return locator;
        } catch (Exception e) {
            Logger.error(
                'RI_Account_AMSharing.start() - Failed to start batch. Error: ' +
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
     * @param scope The list of accounts to share
     */
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        try {
            Logger.info(
                'RI_Account_AMSharing.execute() - Processing batch. Job ID: ' +
                    bc.getJobId() +
                    ', Accounts: ' +
                    scope.size()
            );
            if (
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
            ) {
                List<AccountShare> accountShares = generateAccountSharesForPlatformOrHive(scope);
                Logger.info(
                    'RI_Account_AMSharing.execute() - Generated ' + accountShares.size() + ' shares for Platform/Hive'
                );
                insertAccountShares(accountShares);
            } else if (
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
                agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
            ) {
                List<AccountShare> accountShares = generateAccountSharesForRetail(scope);
                Logger.info(
                    'RI_Account_AMSharing.execute() - Generated ' +
                        accountShares.size() +
                        ' shares for Retail/Franchise'
                );
                insertAccountShares(accountShares);
            } else {
                Logger.error(
                    'RI_Account_AMSharing.execute() - Invalid Agency Type: ' + agencyType + ', Agency ID: ' + agencyId
                );
                Logger.saveLog();
            }
        } catch (Exception e) {
            Logger.error(
                'RI_Account_AMSharing.execute() - Failed to execute batch. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Generate the account shares for platform or hive
     * @param scope The list of accounts to share
     * @return List<AccountShare> The list of account shares
     */
    private List<AccountShare> generateAccountSharesForPlatformOrHive(List<Account> scope) {
        List<AccountShare> accountShares = new List<AccountShare>();
        List<Id> sharingCreatedForIds = new List<Id>();

        for (Account account : scope) {
            Id accountOwnerId = account.OwnerId;
            Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
            if (!agencyManagers.isEmpty()) {
                for (Id agencyManager : agencyManagers) {
                    if (
                        accountOwnerId != agencyManager &&
                        sharingMaps.isAgencyMemberActiveUser.get(agencyManager) == true
                    ) {
                        accountShares.add(getAccountShare(account, agencyManager));
                        sharingCreatedForIds.add(agencyManager);
                    }
                }
            }

            Id producerId = sharingMaps.subProducerProducerIdMap.get(accountOwnerId);
            if (
                producerId != null &&
                !sharingCreatedForIds.contains(producerId) &&
                sharingMaps.isAgencyMemberActiveUser.get(producerId) == true
            ) {
                accountShares.add(getAccountShare(account, producerId));
            }
        }
        return accountShares;
    }

    /**
     * @description Generate the account shares for retail
     * @param scope The list of accounts to share
     * @return List<AccountShare> The list of account shares
     */
    private List<AccountShare> generateAccountSharesForRetail(List<Account> scope) {
        List<AccountShare> accountShares = new List<AccountShare>();

        for (Account account : scope) {
            Id accountOwnerId = account.OwnerId;
            Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
            siblingUserIds.remove(accountOwnerId);

            for (Id siblingUserId : siblingUserIds) {
                if (
                    sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
                    RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
                    sharingMaps.isAgencyMemberActiveUser.get(siblingUserId) == true
                ) {
                    accountShares.add(getAccountShare(account, siblingUserId));
                }
            }
        }
        return accountShares;
    }

    /**
     * @description Get the account share
     * @param account The account to share
     * @param userOrGroupId The user or group ID to share with
     * @return AccountShare The account share
     */
    private AccountShare getAccountShare(Account account, Id userOrGroupId) {
        return new AccountShare(
            AccountId = account.Id,
            UserOrGroupId = userOrGroupId,
            AccountAccessLevel = ACCOUNT_ACCESS_LEVEL,
            OpportunityAccessLevel = OPPORTUNITY_ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    /**
     * @description Insert the account shares
     * @param accountShares The list of account shares to insert
     */
    private void insertAccountShares(List<AccountShare> accountShares) {
        if (!accountShares.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(accountShares, false);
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
                    'RI_Account_AMSharing.logSaveResults() - Failed to insert share at index ' +
                        i +
                        '. Errors: ' +
                        String.join(errorDetails, '; ')
                );
            }
        }
        if (failureCount > 0) {
            Logger.warn(
                'RI_Account_AMSharing.logSaveResults() - Insert results. Success: ' +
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
                'RI_Account_AMSharing.finish() - Batch completed. Job ID: ' + bc.getJobId() + ', Agency ID: ' + agencyId
            );
            Logger.saveLog();
        } catch (Exception e) {
            Logger.error(
                'RI_Account_AMSharing.finish() - Error during finish. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
        }
    }
}
