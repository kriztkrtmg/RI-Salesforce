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
        this.agencyId = agencyId;
        this.sharingMaps = RI_AMSharing_Utility.getSharingMaps(RI_AMSharing_Utility.getAgencyMembersOfAgency(agencyId));

        Agency__c agency = [SELECT Name, Agency_Type__c FROM Agency__c WHERE Id = :agencyId][0];
        this.agencyType = agency.Agency_Type__c;
        this.agencyName = agency.Name;
    }

    /**
     * @description Query locator to get the accounts to share
     * @param bc The batchable context
     * @return Database.QueryLocator The query locator for the accounts to share
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
        ) {
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM Account
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND Branch__c = :agencyName
                ]
            );
        } else {
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM Account
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND Branch__c = 'Platform'
                ]
            );
        }
    }

    /**
     * @description Execute the batch
     * @param bc The batchable context
     * @param scope The list of accounts to share
     */
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
        ) {
            List<AccountShare> accountShares = generateAccountSharesForPlatformOrHive(scope);
            insertAccountShares(accountShares);
        } else if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
        ) {
            List<AccountShare> accountShares = generateAccountSharesForRetail(scope);
            insertAccountShares(accountShares);
        } else {
            Logger.error('Invalid Agency Type - Id : ' + agencyId);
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
                    if (accountOwnerId != agencyManager && sharingMaps.isAgencyMemberActiveUser.get(accountOwnerId)) {
                        accountShares.add(getAccountShare(account, agencyManager));
                        sharingCreatedForIds.add(agencyManager);
                    }
                }
            }

            Id producerId = sharingMaps.subProducerProducerIdMap.get(accountOwnerId);
            if (
                producerId != null &&
                !sharingCreatedForIds.contains(producerId) &&
                sharingMaps.isAgencyMemberActiveUser.get(producerId)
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
                    sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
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
        Logger.info('RI_Account_AMSharing Batch Completed');
        Logger.saveLog();
    }
}
