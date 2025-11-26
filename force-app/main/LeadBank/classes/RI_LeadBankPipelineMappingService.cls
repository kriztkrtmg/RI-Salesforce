/**
 * @description Service class for mapping Policy records to LWC-friendly format
 * @author Renegade AI
 * @group Lead Bank
 */
public without sharing class RI_LeadBankPipelineMappingService {
    /**
     * @description Wrapper class for mapping parameters
     */
    public class MappingParams {
        /** @description List of Policy records */
        public List<VRNA__Policy__c> records { get; set; }
        /** @description Current user ID */
        public Id currentUserId { get; set; }
        /** @description Whether user has admin access */
        public Boolean hasAdminAccess { get; set; }
        /** @description Map indicating if accounts have multiple policies */
        public Map<Id, Boolean> accountHasMultiplePolicies { get; set; }
    }

    /**
     * @description Maps Policy records to maps for LWC consumption
     * @param params MappingParams containing records, user info, and account data
     * @return List<Map<String, Object>> List of maps representing pipeline records
     */
    public static List<Map<String, Object>> mapPolicyRecords(MappingParams params) {
        if (params == null) {
            return new List<Map<String, Object>>();
        }
        return mapPolicyRecordsInternal(params);
    }

    /**
     * @description Internal method to map Policy records using wrapper parameters
     * @param params MappingParams containing mapping details
     * @return List<Map<String, Object>> List of maps representing pipeline records
     */
    private static List<Map<String, Object>> mapPolicyRecordsInternal(MappingParams params) {
        List<Map<String, Object>> results = new List<Map<String, Object>>();

        for (VRNA__Policy__c policy : params.records) {
            PolicyRecordMapParams mapParams = new PolicyRecordMapParams();
            mapParams.policy = policy;
            mapParams.currentUserId = params.currentUserId;
            mapParams.hasAdminAccess = params.hasAdminAccess;
            mapParams.accountHasMultiplePolicies = params.accountHasMultiplePolicies;
            Map<String, Object> recordMap = buildPolicyRecordMapInternal(mapParams);
            results.add(recordMap);
        }

        return results;
    }

    /**
     * @description Wrapper class for policy record map parameters
     */
    private class PolicyRecordMapParams {
        /** @description Policy record */
        public VRNA__Policy__c policy { get; set; }
        /** @description Current user ID */
        public Id currentUserId { get; set; }
        /** @description Whether user has admin access */
        public Boolean hasAdminAccess { get; set; }
        /** @description Map indicating if accounts have multiple policies */
        public Map<Id, Boolean> accountHasMultiplePolicies { get; set; }
    }

    /**
     * @description Internal method to build policy record map using wrapper parameters
     * @param params PolicyRecordMapParams containing policy and context information
     * @return Map<String, Object> Record map for the policy
     */
    private static Map<String, Object> buildPolicyRecordMapInternal(PolicyRecordMapParams params) {
        VRNA__Policy__c policy = params.policy;
        Id currentUserId = params.currentUserId;
        Boolean hasAdminAccess = params.hasAdminAccess;
        Map<Id, Boolean> accountHasMultiplePolicies = params.accountHasMultiplePolicies;

        Boolean canViewSensitiveInfo = hasAdminAccess || (policy.OwnerId == currentUserId);
        Boolean isClaimed = (policy.Lead_Assigned_To__c != null && policy.OwnerId == policy.Lead_Assigned_To__c);

        Map<String, Object> recordMap = new Map<String, Object>{
            'Id' => policy.Id,
            'Name' => policy.Name,
            'accountName' => canViewSensitiveInfo ? policy.VRNA__Account__r?.Name : null,
            'accountId' => canViewSensitiveInfo ? policy.VRNA__Account__c : null,
            'accountUrl' => buildAccountUrl(canViewSensitiveInfo, policy.VRNA__Account__c),
            'policyUrl' => '/lightning/r/VRNA__Policy__c/' + policy.Id + '/view',
            'email' => canViewSensitiveInfo ? policy.VRNA__Account__r?.VRNA__Email__c : null,
            'phone' => getPhoneValue(canViewSensitiveInfo, policy),
            'policyType' => policy.VRNA__Policy_Type__c,
            'Status__c' => policy.VRNA__Status__c,
            'Effective_Date__c' => policy.VRNA__Effective_Date__c,
            'targetPremium' => policy.VRNA__Target_Premium__c,
            'riskState' => policy.VRNA__Policy_Issuing_State_picklist__c,
            'assignedTo' => policy.Lead_Assigned_To__c,
            'department' => policy.VRNA__Department__c,
            'assignedToName' => policy.Lead_Assigned_To__r?.Name,
            'ReferralSource' => policy.VRNA__Account__r?.VRNA__Referral_Source__c,
            'ownerName' => policy.Owner?.Name,
            'ownerId' => policy.OwnerId,
            'createdDate' => policy.CreatedDate,
            'lastModifiedDate' => policy.LastModifiedDate,
            'isClaimed' => isClaimed,
            'claimDate' => isClaimed ? policy.LastModifiedDate : null,
            'assignedWindow' => (policy.Lead_Bank__r != null) ? policy.Lead_Bank__r.Assign_Window__c : null,
            'leadBankTag' => RI_LeadBankTagCalculator.calculateTag(policy, accountHasMultiplePolicies)
        };
        return recordMap;
    }

    /**
     * @description Builds account URL if user can view sensitive info
     * @param canViewSensitiveInfo Whether user can view sensitive info
     * @param accountId Account ID
     * @return String Account URL or null
     */
    private static String buildAccountUrl(Boolean canViewSensitiveInfo, Id accountId) {
        if (canViewSensitiveInfo && accountId != null) {
            return '/lightning/r/Account/' + accountId + '/view';
        }
        return null;
    }

    /**
     * @description Gets phone value based on view permissions
     * @param canViewSensitiveInfo Whether user can view sensitive info
     * @param policy Policy record
     * @return String Phone value or null
     */
    private static String getPhoneValue(Boolean canViewSensitiveInfo, VRNA__Policy__c policy) {
        if (!canViewSensitiveInfo) {
            return null;
        }
        return policy.VRNA__Account__r?.Phone ?? policy.VRNA__Account__r?.VRNA__Cell_Phone__c;
    }
}