/**
 * @description Service class for retrieving branch manager emails for retail agencies for opened task summary report class ( RI_OpenedTaskSummaryReport.cls )
 * @author Sumee
 * @date 2025-12-10
 */
public without sharing class RI_BranchManagerEmailService {
    /**
     * @description Get branch manager emails for policies by matching policy branch to retail agency
     * Matches policy.VRNA__Branch__c -> Agency__c (Name, Type=Retail, Status=Active) -> Agency_Manager__c
     * @param policyMap Map of Policy records by Id
     * @return Map of Policy Id to Branch Manager Email
     */
    public static Map<Id, String> getBranchManagerEmailsForRetailAgencies(Map<Id, VRNA__Policy__c> policyMap) {
        Map<Id, String> policyBranchManagerEmailMap = new Map<Id, String>();

        if (policyMap == null || policyMap.isEmpty()) {
            return policyBranchManagerEmailMap;
        }

        // Collect unique branch names from policies
        Set<String> branchNames = collectBranchNames(policyMap);
        if (branchNames.isEmpty()) {
            return policyBranchManagerEmailMap;
        }

        // Validate CRUD permissions before querying
        if (!Schema.sObjectType.Agency__c.isAccessible()) {
            Logger.error('Insufficient permissions to access Agency__c records');
            return policyBranchManagerEmailMap;
        }

        // Query Agency__c to find retail agencies matching the branch names
        List<Agency__c> agencies = queryRetailAgencies(branchNames);

        // Create map: Branch Name → Agency Manager Email
        Map<String, String> branchToManagerEmailMap = buildBranchToManagerEmailMap(agencies);

        // Map each policy to its branch manager email
        return mapPoliciesToManagerEmails(policyMap, branchToManagerEmailMap);
    }

    /**
     * @description Collects unique branch names from policies
     * @param policyMap Map of Policy records
     * @return Set of branch names
     */
    private static Set<String> collectBranchNames(Map<Id, VRNA__Policy__c> policyMap) {
        Set<String> branchNames = new Set<String>();
        for (VRNA__Policy__c policy : policyMap.values()) {
            if (String.isNotBlank(policy.VRNA__Branch__c)) {
                branchNames.add(policy.VRNA__Branch__c);
            }
        }
        return branchNames;
    }

    /**
     * @description Queries Agency__c records for retail agencies matching branch names
     * @param branchNames Set of branch names from policies
     * @return List of Agency__c records
     */
    private static List<Agency__c> queryRetailAgencies(Set<String> branchNames) {
        return [
            SELECT
                Id,
                Name,
                Agency_Type__c,
                Agency_Status__c,
                Agency_Manager__c,
                Agency_Manager__r.VRNA__Producers_User_Record__r.Email
            FROM Agency__c
            WHERE
                Name IN :branchNames
                AND Agency_Type__c = :RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
                AND Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
                AND Agency_Manager__c != NULL
        ];
    }

    /**
     * @description Builds map of Branch Name to Agency Manager Email
     * @param agencies List of Agency__c records
     * @return Map of Branch Name to Manager Email
     */
    private static Map<String, String> buildBranchToManagerEmailMap(List<Agency__c> agencies) {
        Map<String, String> branchToManagerEmailMap = new Map<String, String>();
        for (Agency__c agency : agencies) {
            String managerEmail = getManagerEmail(agency);
            if (String.isNotBlank(managerEmail)) {
                // If multiple retail agencies have the same name, use the first one found
                if (!branchToManagerEmailMap.containsKey(agency.Name)) {
                    branchToManagerEmailMap.put(agency.Name, managerEmail);
                }
            }
        }
        return branchToManagerEmailMap;
    }

    /**
     * @description Maps policies to their branch manager emails
     * @param policyMap Map of Policy records
     * @param branchToManagerEmailMap Map of Branch Name to Manager Email
     * @return Map of Policy Id to Branch Manager Email
     */
    private static Map<Id, String> mapPoliciesToManagerEmails(
        Map<Id, VRNA__Policy__c> policyMap,
        Map<String, String> branchToManagerEmailMap
    ) {
        Map<Id, String> policyBranchManagerEmailMap = new Map<Id, String>();

        for (VRNA__Policy__c policy : policyMap.values()) {
            if (
                String.isNotBlank(policy.VRNA__Branch__c) && branchToManagerEmailMap.containsKey(policy.VRNA__Branch__c)
            ) {
                String managerEmail = branchToManagerEmailMap.get(policy.VRNA__Branch__c);
                policyBranchManagerEmailMap.put(policy.Id, managerEmail);
            }
        }

        return policyBranchManagerEmailMap;
    }

    /**
     * @description Extracts manager email from Agency__c record
     * Uses User.Email from the agency manager's producer user record
     * @param agency The Agency__c record
     * @return Manager email address or null
     */
    private static String getManagerEmail(Agency__c agency) {
        if (!hasAgencyManager(agency)) {
            return null;
        }

        return getUserEmail(agency);
    }

    /**
     * @description Checks if agency has agency manager
     * @param agency Agency__c record
     * @return true if has agency manager
     */
    private static Boolean hasAgencyManager(Agency__c agency) {
        return agency.Agency_Manager__r != null;
    }

    /**
     * @description Gets user email from agency manager
     * @param agency Agency__c record
     * @return User email or null
     */
    private static String getUserEmail(Agency__c agency) {
        if (agency.Agency_Manager__r.VRNA__Producers_User_Record__r == null) {
            return null;
        }
        return agency.Agency_Manager__r.VRNA__Producers_User_Record__r.Email;
    }
}
