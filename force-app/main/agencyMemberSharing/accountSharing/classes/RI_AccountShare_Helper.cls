public with sharing class RI_AccountShare_Helper {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    /**
     * Method to share Account records with Agency Members
     */
    public static void shareAccountsWithAgencyMembers(Account[] accounts) {
        // Listing out all the account's owner Ids
        Set<Id> accountOwnerIdsSet = new Set<Id>();
        for (Account account : accounts) {
            accountOwnerIdsSet.add(account.OwnerId);
        }

        Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(accountOwnerIdsSet);
        Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
        Map<Id, Agency__c> agencyInfoMap = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
        Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper = RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper(
            allAgencyIds
        );

        List<AccountShare> accountShares = new List<AccountShare>();

        for (Account account : accounts) {
            if (agencyMemberAgencyMap.containsKey(account.OwnerId)) {
                for (Id agencyId : agencyMemberAgencyMap.get(account.OwnerId)) {
                    Agency__c agency = agencyInfoMap.get(agencyId);
                    RI_AMSharing_Utility.AMSharingMapsWrapper wrapper = agencyWiseWrapper.get(agencyId);

                    if (isRetailAgency(agency, account)) {
                        accountShares.addAll(generateAccountSharesForRetail(account, wrapper));
                    } else if (isPlatformOrHiveAgency(agency, account)) {
                        accountShares.addAll(generateAccountSharesForPlatformOrHive(account, wrapper));
                    } else {
                        Logger.error('Invalid Agency Type for Agency: ' + agencyId);
                    }
                }
            }
        }

        if (!accountShares.isEmpty()) {
            new RI_Without_Sharing_Account().insertAccountShares(accountShares);
        }
    }

    private static Boolean isRetailAgency(Agency__c agency, Account account) {
        return agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL && agency.Name == account.Branch__c;
    }

    private static Boolean isPlatformOrHiveAgency(Agency__c agency, Account account) {
        return (agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
            agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM) && account.Branch__c == 'Platform';
    }

    private static List<AccountShare> generateAccountSharesForPlatformOrHive(
        Account account,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<AccountShare> accountShares = new List<AccountShare>();
        List<Id> sharingCreatedForIds = new List<Id>();

        for (Id agencyManagerId : sharingMaps.agencyMembersWithManagersRoles) {
            if (account.OwnerId != agencyManagerId && sharingMaps.isAgencyMemberActiveUser.get(agencyManagerId)) {
                accountShares.add(createAccountShare(account, agencyManagerId));
                sharingCreatedForIds.add(agencyManagerId);
            }
        }

        Id producerId = sharingMaps.subProducerProducerIdMap.get(account.OwnerId);
        if (
            producerId != null &&
            !sharingCreatedForIds.contains(producerId) &&
            sharingMaps.isAgencyMemberActiveUser.get(producerId)
        ) {
            accountShares.add(createAccountShare(account, producerId));
        }

        return accountShares;
    }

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
                sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
            ) {
                accountShares.add(createAccountShare(account, siblingUserId));
            }
        }
        return accountShares;
    }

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
     * Without Sharing is used because we are trying to give access
     * of records to the User who doesn't have the access
     */
    private without sharing class RI_Without_Sharing_Account {
        private void insertAccountShares(List<AccountShare> accountShares) {
            List<Database.SaveResult> result = Database.insert(accountShares, false);
        }
    }
}
