/**
 * @description Helper class to share Policy records with Agency Members
 */
public with sharing class RI_PolicyShare_Helper {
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
     * @description Method to share the Policy record that
     * was inserted with Account Owner if the
     * Account Owner is different that Policy Owner
     * @param policies The list of Policy records to share
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static void sharePolicyRecordWithAccountOwner(VRNA__Policy__c[] policies) {
        try {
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
                Id accountOwnerId = accountToOwnerMap.get(policy.VRNA__Account__c);
                if (accountOwnerId != null && accountOwnerId != policy.OwnerId) {
                    policyShares.add(createPolicyShare(policy, accountOwnerId));
                }
            }

            if (!policyShares.isEmpty()) {
                new RI_Without_Sharing_Policy().insertPolicyShares(policyShares);
            }
        } catch (Exception e) {
            Logger.error(
                'RI_PolicyShare_Helper.sharePolicyRecordWithAccountOwner() - Failed. Policies: ' +
                    policies.size() +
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
     * @description Method to share Policy records with Agency Members
     * @param policies The list of Policy records to share
     */
    public static void sharePoliciesWithAgencyMembers(VRNA__Policy__c[] policies) {
        try {
            Set<Id> policyOwnerIdsSet = collectPolicyOwnerIds(policies);
            Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(policyOwnerIdsSet);
            Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
            Map<Id, Agency__c> agencyInfoMap = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
            Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseWrapper = RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper(
                allAgencyIds
            );

            AgencySharingContext context = new AgencySharingContext(agencyInfoMap, agencyWiseWrapper);
            List<VRNA__Policy__Share> policyShares = processPoliciesForAgencySharing(
                policies,
                agencyMemberAgencyMap,
                context
            );

            if (!policyShares.isEmpty()) {
                new RI_Without_Sharing_Policy().insertPolicyShares(policyShares);
            }
        } catch (Exception e) {
            Logger.error(
                'RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers() - Failed. Policies: ' +
                    policies.size() +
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
     * @description Collect all policy owner IDs
     * @param policies The list of Policy records
     * @return Set<Id> Set of owner IDs
     */
    private static Set<Id> collectPolicyOwnerIds(VRNA__Policy__c[] policies) {
        Set<Id> policyOwnerIdsSet = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            policyOwnerIdsSet.add(policy.OwnerId);
        }
        return policyOwnerIdsSet;
    }

    /**
     * @description Process policies and generate shares for agency members
     * @param policies The list of Policy records
     * @param agencyMemberAgencyMap Map of owner IDs to agency IDs
     * @param context The agency sharing context
     * @return List<VRNA__Policy__Share> List of policy shares to create
     */
    private static List<VRNA__Policy__Share> processPoliciesForAgencySharing(
        VRNA__Policy__c[] policies,
        Map<Id, Set<Id>> agencyMemberAgencyMap,
        AgencySharingContext context
    ) {
        List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

        for (VRNA__Policy__c policy : policies) {
            if (agencyMemberAgencyMap.containsKey(policy.OwnerId)) {
                policyShares.addAll(
                    processAgenciesForPolicy(policy, agencyMemberAgencyMap.get(policy.OwnerId), context)
                );
            }
        }

        return policyShares;
    }

    /**
     * @description Process all agencies for a single policy
     * @param policy The Policy record
     * @param agencyIds Set of agency IDs for the policy owner
     * @param context The agency sharing context
     * @return List<VRNA__Policy__Share> List of policy shares generated
     */
    private static List<VRNA__Policy__Share> processAgenciesForPolicy(
        VRNA__Policy__c policy,
        Set<Id> agencyIds,
        AgencySharingContext context
    ) {
        List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

        for (Id agencyId : agencyIds) {
            List<VRNA__Policy__Share> shares = processAgencyForPolicy(policy, agencyId, context);
            if (shares != null) {
                policyShares.addAll(shares);
            }
        }

        return policyShares;
    }

    /**
     * @description Process a single agency for a policy and generate shares
     * @param policy The Policy record
     * @param agencyId The agency ID to process
     * @param context The agency sharing context
     * @return List<VRNA__Policy__Share> List of policy shares generated, or null if validation failed
     */
    private static List<VRNA__Policy__Share> processAgencyForPolicy(
        VRNA__Policy__c policy,
        Id agencyId,
        AgencySharingContext context
    ) {
        Agency__c agency = context.agencyInfoMap.get(agencyId);
        if (agency == null) {
            Logger.error('Agency not found for Agency ID: ' + agencyId + ', Policy ID: ' + policy.Id);
            return null;
        }

        RI_AMSharing_Utility.AMSharingMapsWrapper wrapper = context.agencyWiseWrapper.get(agencyId);
        if (wrapper == null) {
            Logger.error('Agency sharing wrapper not found for Agency ID: ' + agencyId + ', Policy ID: ' + policy.Id);
            return null;
        }

        return generateSharesForAgencyType(policy, agency, agencyId, wrapper);
    }

    /**
     * @description Generate shares based on agency type
     * @param policy The Policy record
     * @param agency The Agency record
     * @param agencyId The agency ID
     * @param wrapper The sharing maps wrapper
     * @return List<VRNA__Policy__Share> List of policy shares generated
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<VRNA__Policy__Share> generateSharesForAgencyType(
        VRNA__Policy__c policy,
        Agency__c agency,
        Id agencyId,
        RI_AMSharing_Utility.AMSharingMapsWrapper wrapper
    ) {
        if (isRetailAgency(agency, policy)) {
            return generatePolicySharesForRetail(policy, wrapper);
        }
        if (isPlatformOrHiveAgency(agency, policy)) {
            return generatePolicySharesForPlatformOrHive(policy, wrapper);
        }

        Logger.error(
            'Invalid Agency Type for Agency: ' +
                agencyId +
                ', Agency Name: ' +
                agency.Name +
                ', Agency Type: ' +
                agency.Agency_Type__c +
                ', Policy Branch: ' +
                policy.VRNA__Branch__c +
                ', Policy ID: ' +
                policy.Id
        );
        return new List<VRNA__Policy__Share>();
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
            policy.VRNA__Agency__c == 'Renegade Insurance LLC';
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
            if (
                policy.OwnerId != agencyManagerId &&
                sharingMaps.isAgencyMemberActiveUser.get(agencyManagerId) == true
            ) {
                policyShares.add(createPolicyShare(policy, agencyManagerId));
                sharingCreatedForIds.add(agencyManagerId);
            }
        }

        Id producerId = sharingMaps.subProducerProducerIdMap.get(policy.OwnerId);
        if (
            producerId != null &&
            !sharingCreatedForIds.contains(producerId) &&
            sharingMaps.isAgencyMemberActiveUser.get(producerId) == true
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
                sharingMaps.isAgencyMemberActiveUser.get(siblingUserId) == true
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
            List<Database.SaveResult> results = Database.insert(policyShares, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    for (Database.Error err : results[i].getErrors()) {
                        Logger.error(
                            'RI_PolicyShare_Helper.insertPolicyShares() - Failed at index ' +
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
