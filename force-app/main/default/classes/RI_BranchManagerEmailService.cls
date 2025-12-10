/**
 * @description Service class for retrieving branch manager emails for retail agencies for opened task summary report class ( RI_OpenedTaskSummaryReport.cls )
 * @author Sumee
 * @date 2025-12-10
 */
public without sharing class RI_BranchManagerEmailService {
    /**
     * @description Get branch manager emails for policies with retail agencies producers
     * Users policy.VRNA__Primary_Producer__c -> Agency_Member__c -> Agency__c -> Agency_Manager__c
     * @param policyMap Map of Policy records by Id
     * @return Map of Policy Id to Branch Manager Email
     */
    public static Map<Id, String> getBranchManagerEmailsForRetailAgencies(Map<Id, VRNA__Policy__c> policyMap) {
        Map<Id, String> policyBranchManagerEmailMap = new Map<Id, String>();

        if (policyMap == null || policyMap.isEmpty()) {
            return policyBranchManagerEmailMap;
        }

        // Collect unique Primary Producer IDs from policies
        Set<Id> producerUsersIds = collectProducerUserIds(policyMap);
        if (producerUsersIds.isEmpty()) {
            return policyBranchManagerEmailMap;
        }

        // Validate CRUD permissions before querying
        if (!Schema.sObjectType.Agency_Member__c.isAccessible()) {
            Logger.error('Insufficient permissions to access Agency_Member__c records');
            return policyBranchManagerEmailMap;
        }

        // Query Agency_Member__c to find agencies for these producers
        List<Agency_Member__c> agencyMembers = queryAgencyMembers(producerUsersIds);

        // Create map: Producer User ID → Agency Member (for retail agencies)
        Map<Id, Agency_Member__c> producerToAgencyMemberMap = buildProducerToAgencyMemberMap(agencyMembers);

        // Map each policy to its producer's branch manager email
        return mapPoliciesToManagerEmails(policyMap, producerToAgencyMemberMap);
    }

    /**
     * @description Collects unique Primary Producer IDs from policies
     * @param policyMap Map of Policy records
     * @return Set of Producer User IDs
     */
    private static Set<Id> collectProducerUserIds(Map<Id, VRNA__Policy__c> policyMap) {
        Set<Id> producerUsersIds = new Set<Id>();
        for (VRNA__Policy__c policy : policyMap.values()) {
            if (policy.VRNA__Primary_Producer__c != null) {
                producerUsersIds.add(policy.VRNA__Primary_Producer__c);
            }
        }
        return producerUsersIds;
    }

    /**
     * @description Queries Agency_Member__c records for retail agencies
     * @param producerUsersIds Set of Producer User IDs
     * @return List of Agency_Member__c records
     */
    private static List<Agency_Member__c> queryAgencyMembers(Set<Id> producerUsersIds) {
        return [
            SELECT
                Id,
                User__c,
                Agency__r.Id,
                Agency__r.Name,
                Agency__r.Agency_Type__c,
                Agency__r.Agency_Status__c,
                Agency__r.Agency_Manager__c,
                Agency__r.Agency_Manager__r.VRNA__Producers_User_Record__r.Email,
                Agency__r.Agency_Manager__r.VRNA__Email__c
            FROM Agency_Member__c
            WHERE
                User__c IN :producerUsersIds
                AND Active_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
                AND Agency__r.Agency_Type__c = :RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
                AND Agency__r.Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
                AND Agency__r.Agency_Manager__c != NULL
        ];
    }

    /**
     * @description Builds map of Producer User ID to Agency Member
     * @param agencyMembers List of Agency_Member__c records
     * @return Map of Producer User ID to Agency Member
     */
    private static Map<Id, Agency_Member__c> buildProducerToAgencyMemberMap(List<Agency_Member__c> agencyMembers) {
        Map<Id, Agency_Member__c> producerToAgencyMemberMap = new Map<Id, Agency_Member__c>();
        for (Agency_Member__c member : agencyMembers) {
            // If producer belongs to multiple retail agencies, use the first one found
            if (!producerToAgencyMemberMap.containsKey(member.User__c)) {
                producerToAgencyMemberMap.put(member.User__c, member);
            }
        }
        return producerToAgencyMemberMap;
    }

    /**
     * @description Maps policies to their branch manager emails
     * @param policyMap Map of Policy records
     * @param producerToAgencyMemberMap Map of Producer User ID to Agency Member
     * @return Map of Policy Id to Branch Manager Email
     */
    private static Map<Id, String> mapPoliciesToManagerEmails(
        Map<Id, VRNA__Policy__c> policyMap,
        Map<Id, Agency_Member__c> producerToAgencyMemberMap
    ) {
        Map<Id, String> policyBranchManagerEmailMap = new Map<Id, String>();

        for (VRNA__Policy__c policy : policyMap.values()) {
            if (!hasValidProducer(policy, producerToAgencyMemberMap)) {
                continue;
            }

            Agency_Member__c member = producerToAgencyMemberMap.get(policy.VRNA__Primary_Producer__c);
            String managerEmail = getManagerEmail(member);

            if (String.isNotBlank(managerEmail)) {
                policyBranchManagerEmailMap.put(policy.Id, managerEmail);
            }
        }

        return policyBranchManagerEmailMap;
    }

    /**
     * @description Checks if policy has a valid producer in the map
     * @param policy Policy record
     * @param producerToAgencyMemberMap Map of Producer User ID to Agency Member
     * @return true if policy has valid producer
     */
    private static Boolean hasValidProducer(
        VRNA__Policy__c policy,
        Map<Id, Agency_Member__c> producerToAgencyMemberMap
    ) {
        return policy.VRNA__Primary_Producer__c != null &&
            producerToAgencyMemberMap.containsKey(policy.VRNA__Primary_Producer__c);
    }

    /**
     * @description Extracts manager email from Agency_Member__c record
     * Prefers User.Email over Account.VRNA__Email__c (more reliable)
     * @param member The Agency_Member__c record
     * @return Manager email address or null
     */
    private static String getManagerEmail(Agency_Member__c member) {
        if (!hasAgencyManager(member)) {
            return null;
        }

        // Prefer User.Email over Account.VRNA__Email__c (more reliable)
        String userEmail = getUserEmail(member);
        if (String.isNotBlank(userEmail)) {
            return userEmail;
        }

        return getAccountEmail(member);
    }

    /**
     * @description Checks if member has agency manager
     * @param member Agency_Member__c record
     * @return true if has agency manager
     */
    private static Boolean hasAgencyManager(Agency_Member__c member) {
        return member.Agency__r != null && member.Agency__r.Agency_Manager__r != null;
    }

    /**
     * @description Gets user email from agency manager
     * @param member Agency_Member__c record
     * @return User email or null
     */
    private static String getUserEmail(Agency_Member__c member) {
        if (member.Agency__r.Agency_Manager__r.VRNA__Producers_User_Record__r == null) {
            return null;
        }
        return member.Agency__r.Agency_Manager__r.VRNA__Producers_User_Record__r.Email;
    }

    /**
     * @description Gets account email from agency manager
     * @param member Agency_Member__c record
     * @return Account email or null
     */
    private static String getAccountEmail(Agency_Member__c member) {
        if (member.Agency__r.Agency_Manager__r == null) {
            return null;
        }
        return member.Agency__r.Agency_Manager__r.VRNA__Email__c;
    }
}
