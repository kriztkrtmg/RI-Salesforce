/**
 * @description Helper class to share Policy records with Agency Members
 */
public with sharing class RI_PolicyShare_Helper {
    private static final String ACCESS_LEVEL = 'Edit';
    private static final String ROW_CAUSE = 'Manual';

    /**
     * @description Method to share the Policy record that
     * was inserted with Account Owner if the
     * Account Owner is different that Policy Owner
     * @param policies The list of Policy records to share
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static void sharePolicyRecordWithAccountOwner(VRNA__Policy__c[] policies) {
        Map<Id, Id> accountToOwnerMap = new Map<Id, Id>();
        for (Account account : [
            SELECT Id, OwnerId
            FROM Account
            WHERE Id IN (SELECT VRNA__Account__c FROM VRNA__Policy__c WHERE Id IN :policies)
        ]) {
            accountToOwnerMap.put(account.Id, account.OwnerId);
        }

        List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

        for (VRNA__Policy__c policy : policies) {
            if (accountToOwnerMap.get(policy.VRNA__Account__c) != policy.OwnerId) {
                policyShares.add(createPolicyShare(policy, accountToOwnerMap.get(policy.VRNA__Account__c)));
            }
        }

        if (!policyShares.isEmpty()) {
            new RI_Without_Sharing_Policy().insertPolicyShares(policyShares);
        }
    }

    /**
     * @description Method to share Policy records with Agency Members
     * @param policies The list of Policy records to share
     */
    public static void sharePoliciesWithAgencyMembers(VRNA__Policy__c[] policies) {
        // Listing out all the policy's owner Ids
        Set<Id> policyOwnerIdsSet = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            policyOwnerIdsSet.add(policy.OwnerId);
        }

        Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(policyOwnerIdsSet);
        Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
        Map<Id, Agency__c> agencyInfoMap = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
        Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper = RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper(
            allAgencyIds
        );

        List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

        for (VRNA__Policy__c policy : policies) {
            if (agencyMemberAgencyMap.containsKey(policy.OwnerId)) {
                for (Id agencyId : agencyMemberAgencyMap.get(policy.OwnerId)) {
                    Agency__c agency = agencyInfoMap.get(agencyId);
                    RI_AMSharing_Utility.AMSharingMapsWrapper wrapper = agencyWiseWrapper.get(agencyId);

                    if (isRetailAgency(agency, policy)) {
                        policyShares.addAll(generatePolicySharesForRetail(policy, wrapper));
                    } else if (isPlatformOrHiveAgency(agency, policy)) {
                        policyShares.addAll(generatePolicySharesForPlatformOrHive(policy, wrapper));
                    } else {
                        Logger.error('Invalid Agency Type for Agency: ' + agencyId);
                    }
                }
            }
        }

        if (!policyShares.isEmpty()) {
            new RI_Without_Sharing_Policy().insertPolicyShares(policyShares);
        }
    }

    /**
     * @description Check if the agency is a retail agency or franchise
     * @param agency The agency to check
     * @param policy The policy to check
     * @return Boolean True if the agency is a retail agency or franchise, false otherwise
     */
    private static Boolean isRetailAgency(Agency__c agency, VRNA__Policy__c policy) {
        return (agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE) &&
            agency.Name == policy.VRNA__Branch__c;
    }

    /**
     * @description Check if the agency is a platform or hive agency
     * @param agency The agency to check
     * @param policy The policy to check
     * @return Boolean True if the agency is a platform or hive agency, false otherwise
     */
    private static Boolean isPlatformOrHiveAgency(Agency__c agency, VRNA__Policy__c policy) {
        return (agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
            agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM) &&
            policy.VRNA__Branch__c == 'Platform';
    }

    /**
     * @description Generate the policy shares for platform or hive
     * @param policy The policy to share
     * @param sharingMaps The sharing maps
     * @return List<VRNA__Policy__Share> The list of policy shares
     */
    private static List<VRNA__Policy__Share> generatePolicySharesForPlatformOrHive(
        VRNA__Policy__c policy,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();
        List<Id> sharingCreatedForIds = new List<Id>();

        for (Id agencyManagerId : sharingMaps.agencyMembersWithManagersRoles) {
            if (policy.OwnerId != agencyManagerId && sharingMaps.isAgencyMemberActiveUser.get(agencyManagerId)) {
                policyShares.add(createPolicyShare(policy, agencyManagerId));
                sharingCreatedForIds.add(agencyManagerId);
            }
        }

        Id producerId = sharingMaps.subProducerProducerIdMap.get(policy.OwnerId);
        if (
            producerId != null &&
            !sharingCreatedForIds.contains(producerId) &&
            sharingMaps.isAgencyMemberActiveUser.get(producerId)
        ) {
            policyShares.add(createPolicyShare(policy, producerId));
        }

        return policyShares;
    }

    /**
     * @description Generate the policy shares for retail
     * @param policy The policy to share
     * @param sharingMaps The sharing maps
     * @return List<VRNA__Policy__Share> The list of policy shares
     */
    private static List<VRNA__Policy__Share> generatePolicySharesForRetail(
        VRNA__Policy__c policy,
        RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
    ) {
        List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

        for (Id siblingUserId : sharingMaps.agencyMembersOfAgency) {
            if (
                siblingUserId != policy.OwnerId &&
                sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
                RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
                sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
            ) {
                policyShares.add(createPolicyShare(policy, siblingUserId));
            }
        }
        return policyShares;
    }

    /**
     * @description Create a policy share
     * @param policy The policy to share
     * @param userOrGroupId The user or group ID to share with
     * @return VRNA__Policy__Share The policy share
     */
    private static VRNA__Policy__Share createPolicyShare(VRNA__Policy__c policy, Id userOrGroupId) {
        return new VRNA__Policy__Share(
            ParentId = policy.Id,
            UserOrGroupId = userOrGroupId,
            AccessLevel = ACCESS_LEVEL,
            RowCause = ROW_CAUSE
        );
    }

    /**
     * @description Without Sharing is used because we are trying to give access
     * of records to the User who doesn't have the access
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private without sharing class RI_Without_Sharing_Policy {
        /**
         * @description Insert the policy shares
         * @param policyShares The list of policy shares to insert
         */
        private void insertPolicyShares(List<VRNA__Policy__Share> policyShares) {
            Database.insert(policyShares, false);
        }
    }
}
