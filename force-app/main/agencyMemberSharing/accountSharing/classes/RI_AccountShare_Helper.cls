/**
 * @description Helper class to share Account records with Agency Members
 */
public with sharing class RI_AccountShare_Helper {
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
     * @description Method to share Account records with Agency Members
     * @param accounts The list of accounts to share
     */
    public static void shareAccountsWithAgencyMembers(Account[] accounts) {
        try {
            Set<Id> accountOwnerIdsSet = collectAccountOwnerIds(accounts);
            Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(accountOwnerIdsSet);
            Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
            Map<Id, Agency__c> agencyInfoMap = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
            Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper = RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper(
                allAgencyIds
            );

            AgencySharingContext context = new AgencySharingContext(agencyInfoMap, agencyWiseWrapper);
            List<AccountShare> accountShares = processAccountsForAgencySharing(
                accounts,
                agencyMemberAgencyMap,
                context
            );

            if (!accountShares.isEmpty()) {
                new RI_Without_Sharing_Account().insertAccountShares(accountShares);
            }
        } catch (Exception e) {
            Logger.error(
                'RI_AccountShare_Helper.shareAccountsWithAgencyMembers() - Failed. Accounts: ' +
                    accounts.size() +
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
     * @description Collect all account owner IDs
     * @param accounts The list of Account records
     * @return Set<Id> Set of owner IDs
     */
    private static Set<Id> collectAccountOwnerIds(Account[] accounts) {
        Set<Id> accountOwnerIdsSet = new Set<Id>();
        for (Account account : accounts) {
            accountOwnerIdsSet.add(account.OwnerId);
        }
        return accountOwnerIdsSet;
    }

    /**
     * @description Process accounts and generate shares for agency members
     * @param accounts The list of Account records
     * @param agencyMemberAgencyMap Map of owner IDs to agency IDs
     * @param context The agency sharing context
     * @return List<AccountShare> List of account shares to create
     */
    private static List<AccountShare> processAccountsForAgencySharing(
        Account[] accounts,
        Map<Id, Set<Id>> agencyMemberAgencyMap,
        AgencySharingContext context
    ) {
        List<AccountShare> accountShares = new List<AccountShare>();

        for (Account account : accounts) {
            if (agencyMemberAgencyMap.containsKey(account.OwnerId)) {
                accountShares.addAll(
                    processAgenciesForAccount(account, agencyMemberAgencyMap.get(account.OwnerId), context)
                );
            }
        }

        return accountShares;
    }

    /**
     * @description Process all agencies for a single account
     * @param account The Account record
     * @param agencyIds Set of agency IDs for the account owner
     * @param context The agency sharing context
     * @return List<AccountShare> List of account shares generated
     */
    private static List<AccountShare> processAgenciesForAccount(
        Account account,
        Set<Id> agencyIds,
        AgencySharingContext context
    ) {
        List<AccountShare> accountShares = new List<AccountShare>();

        for (Id agencyId : agencyIds) {
            List<AccountShare> shares = processAgencyForAccount(account, agencyId, context);
            if (shares != null) {
                accountShares.addAll(shares);
            }
        }

        return accountShares;
    }

    /**
     * @description Process a single agency for an account and generate shares
     * @param account The Account record
     * @param agencyId The agency ID to process
     * @param context The agency sharing context
     * @return List<AccountShare> List of account shares generated, or null if validation failed
     */
    private static List<AccountShare> processAgencyForAccount(
        Account account,
        Id agencyId,
        AgencySharingContext context
    ) {
        Agency__c agency = context.agencyInfoMap.get(agencyId);
        if (agency == null) {
            Logger.error('Agency not found for Agency ID: ' + agencyId + ', Account ID: ' + account.Id);
            return null;
        }

        RI_AMSharing_Utility.AMSharingMapsWrapper wrapper = context.agencyWiseWrapper.get(agencyId);
        if (wrapper == null) {
            Logger.error('Agency sharing wrapper not found for Agency ID: ' + agencyId + ', Account ID: ' + account.Id);
            return null;
        }

        return generateSharesForAgencyType(account, agency, agencyId, wrapper);
    }

    /**
     * @description Generate shares based on agency type
     * @param account The Account record
     * @param agency The Agency record
     * @param agencyId The agency ID
     * @param wrapper The sharing maps wrapper
     * @return List<AccountShare> List of account shares generated
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<AccountShare> generateSharesForAgencyType(
        Account account,
        Agency__c agency,
        Id agencyId,
        RI_AMSharing_Utility.AMSharingMapsWrapper wrapper
    ) {
        if (isRetailAgency(agency, account)) {
            return generateAccountSharesForRetail(account, wrapper);
        }
        if (isPlatformOrHiveAgency(agency, account)) {
            return generateAccountSharesForPlatformOrHive(account, wrapper);
        }

        Logger.error(
            'Invalid Agency Type for Agency: ' +
                agencyId +
                ', Agency Name: ' +
                agency.Name +
                ', Agency Type: ' +
                agency.Agency_Type__c +
                ', Account Branch: ' +
                account.Branch__c +
                ', Account ID: ' +
                account.Id
        );
        return new List<AccountShare>();
    }

    /**
     * @description Check if the agency is a retail agency or franchise
     * @param agency The agency to check
     * @param account The account to check
     * @return Boolean True if the agency is a retail agency or franchise, false otherwise
     */
    private static Boolean isRetailAgency(Agency__c agency, Account account) {
        return (agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE) && agency.Name == account.Branch__c;
    }

    /**
     * @description Check if the agency is a platform or hive agency
     * @param agency The agency to check
     * @param account The account to check
     * @return Boolean True if the agency is a platform or hive agency, false otherwise
     */
    private static Boolean isPlatformOrHiveAgency(Agency__c agency, Account account) {
        return (agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
            agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM) && account.Agency__c == 'Renegade Insurance LLC';
    }

    /**
     * @description Generate the account shares for platform or hive
     * @param account The account to share
     * @param sharingMaps The sharing maps
     * @return List<AccountShare> The list of account shares
     */
    private static List<AccountShare> generateAccountSharesForPlatformOrHive(
        Account account,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<AccountShare> accountShares = new List<AccountShare>();
        List<Id> sharingCreatedForIds = new List<Id>();

        for (Id agencyManagerId : sharingMaps.agencyMembersWithManagersRoles) {
            if (
                account.OwnerId != agencyManagerId &&
                sharingMaps.isAgencyMemberActiveUser.get(agencyManagerId) == true
            ) {
                accountShares.add(createAccountShare(account, agencyManagerId));
                sharingCreatedForIds.add(agencyManagerId);
            }
        }

        Id producerId = sharingMaps.subProducerProducerIdMap.get(account.OwnerId);
        if (
            producerId != null &&
            !sharingCreatedForIds.contains(producerId) &&
            sharingMaps.isAgencyMemberActiveUser.get(producerId) == true
        ) {
            accountShares.add(createAccountShare(account, producerId));
        }

        return accountShares;
    }

    /**
     * @description Generate the account shares for retail
     * @param account The account to share
     * @param sharingMaps The sharing maps
     * @return List<AccountShare> The list of account shares
     */
    private static List<AccountShare> generateAccountSharesForRetail(
        Account account,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<AccountShare> accountShares = new List<AccountShare>();

        for (Id siblingUserId : sharingMaps.agencyMembersOfAgency) {
            if (
                siblingUserId != account.OwnerId &&
                sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
                RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
                sharingMaps.isAgencyMemberActiveUser.get(siblingUserId) == true
            ) {
                accountShares.add(createAccountShare(account, siblingUserId));
            }
        }
        return accountShares;
    }

    /**
     * @description Create an account share
     * @param account The account to share
     * @param userOrGroupId The user or group ID to share with
     * @return AccountShare The account share
     */
    private static AccountShare createAccountShare(Account account, Id userOrGroupId) {
        return new AccountShare(
            AccountId = account.Id,
            UserOrGroupId = userOrGroupId,
            AccountAccessLevel = ACCESS_LEVEL,
            OpportunityAccessLevel = ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    /**
     * @description Without Sharing is used because we are trying to give access
     * of records to the User who doesn't have the access
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private without sharing class RI_Without_Sharing_Account {
        /**
         * @description Insert the account shares
         * @param accountShares The list of account shares to insert
         */
        private void insertAccountShares(List<AccountShare> accountShares) {
            List<Database.SaveResult> results = Database.insert(accountShares, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    for (Database.Error err : results[i].getErrors()) {
                        Logger.error(
                            'RI_AccountShare_Helper.insertAccountShares() - Failed at index ' +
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
