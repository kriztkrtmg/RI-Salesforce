/**
 * @description Service class for Lead Bank claim operations
 * @author Lead Bank Team
 * @group Lead Bank
 */
public without sharing class RI_LeadBankClaimService {
    /**
     * @description Validates Owner field access
     */
    public static void validateOwnerFieldAccess() {
        if (!Schema.sObjectType.VRNA__Policy__c.fields.OwnerId.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Owner field.');
        }
    }

    /**
     * @description Gets policy record for claim
     * @param policyId Policy ID
     * @return VRNA__Policy__c Policy record
     */
    public static VRNA__Policy__c getPolicyForClaim(Id policyId) {
        // CRUD check before SOQL query
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Policy records.');
        }

        return [
            SELECT Id, Lead_Assigned_To__c, OwnerId, Creation_Source__c, VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
    }

    /**
     * @description Verifies that lead is assigned to the current user
     * @param policy Policy record
     * @param currentUserId Current user ID
     */
    public static void verifyLeadAssignedToUser(VRNA__Policy__c policy, Id currentUserId) {
        if (policy.Lead_Assigned_To__c != currentUserId) {
            throw new AuraHandledException('This lead is not assigned to you.');
        }
    }

    /**
     * @description Updates policy ownership
     * @param policy Policy record
     * @param currentUserId Current user ID
     */
    public static void updatePolicyOwnership(VRNA__Policy__c policy, Id currentUserId) {
        // CRUD check before DML operation
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Policy records.');
        }

        policy.Lead_Assigned_To__c = currentUserId;
        RI_LeadBankPolicyOwnershipService.updatePolicyOwnershipFromEmployeeAccount(policy, currentUserId);
        update policy;
    }
}