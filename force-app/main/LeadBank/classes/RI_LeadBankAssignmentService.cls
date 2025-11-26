/**
 * @description Service class for Lead Bank assignment operations
 * @author Lead Bank Team
 * @group Lead Bank
 */
public without sharing class RI_LeadBankAssignmentService {
    /**
     * @description Wrapper class for assignment parameters
     */
    public class AssignmentParams {
        /** @description Policy ID */
        public Id policyId { get; set; }
        /** @description User ID to assign to */
        public Id assignedToUserId { get; set; }
        /** @description Assignment window date */
        public Date assignWindowDate { get; set; }
        /** @description Assignment type */
        public String assignType { get; set; }
    }

    /**
     * @description Validates Policy update access
     */
    public static void validatePolicyUpdateAccess() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Policy records.');
        }
    }

    /**
     * @description Validates Lead Assigned To field access
     */
    public static void validateLeadAssignedToFieldAccess() {
        if (!Schema.sObjectType.VRNA__Policy__c.fields.Lead_Assigned_To__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Lead Assigned To field.');
        }
    }

    /**
     * @description Gets policy record for assignment
     * @param policyId Policy ID
     * @return VRNA__Policy__c Policy record
     */
    public static VRNA__Policy__c getPolicyForAssignment(Id policyId) {
        // CRUD check before SOQL query
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Policy records.');
        }

        return [
            SELECT
                Id,
                Lead_Assigned_To__c,
                Creation_Source__c,
                VRNA__Policy_Type__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Target_Premium__c,
                VRNA__Department__c,
                Lead_Bank__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
    }

    /**
     * @description Verifies that policy is a Lead Bank policy
     * @param policy Policy record
     */
    public static void verifyLeadBankPolicy(VRNA__Policy__c policy) {
        if (policy.Creation_Source__c != 'Lead Bank') {
            throw new AuraHandledException('This policy is not a Lead Bank lead.');
        }
    }

    /**
     * @description Processes assignment based on assign type
     * @param policy Policy record
     * @param params Assignment parameters
     */
    public static void processAssignment(VRNA__Policy__c policy, AssignmentParams params) {
        if (params.assignType == 're-assign') {
            handleReassign(params.policyId, params.assignedToUserId, params.assignWindowDate);
        } else if (params.assignType == 'assign') {
            policy.Lead_Bank__c = handleAssign(policy, params.assignedToUserId, params.assignWindowDate);
        }
    }

    /**
     * @description Handles re-assignment of a lead
     * @param policyId Policy ID
     * @param assignedToUserId User ID to assign to
     * @param assignWindowDate Assignment window date
     */
    public static void handleReassign(Id policyId, Id assignedToUserId, Date assignWindowDate) {
        validateLeadBankAccess();

        // CRUD check before SOQL query
        if (!Schema.sObjectType.Lead_Bank__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Lead Bank records.');
        }

        Lead_Bank__c leadBank = [
            SELECT Id, Lead_Assigned_To__c, Assign_Window__c
            FROM Lead_Bank__c
            WHERE Policy__c = :policyId
            LIMIT 1
        ];
        leadBank.Lead_Assigned_To__c = assignedToUserId;
        if (assignWindowDate != null) {
            leadBank.Assign_Window__c = assignWindowDate;
        }
        update leadBank;
    }

    /**
     * @description Handles assignment of a new lead
     * @param policy Policy record
     * @param assignedToUserId User ID to assign to
     * @param assignWindowDate Assignment window date
     * @return Id Lead Bank record ID
     */
    public static Id handleAssign(VRNA__Policy__c policy, Id assignedToUserId, Date assignWindowDate) {
        validateLeadBankCreateAccess();

        Lead_Bank__c newLeadBank = new Lead_Bank__c();
        newLeadBank.Policy__c = policy.Id;
        newLeadBank.Policy_Type__c = policy.VRNA__Policy_Type__c;
        newLeadBank.Risk_State__c = policy.VRNA__Policy_Issuing_State_picklist__c;
        newLeadBank.Target_Premium__c = policy.VRNA__Target_Premium__c;
        newLeadBank.Department__c = policy.VRNA__Department__c;
        newLeadBank.Lead_Assigned_To__c = assignedToUserId;
        newLeadBank.Lead_Status__c = 'Unclaimed';
        if (assignWindowDate != null) {
            newLeadBank.Assign_Window__c = assignWindowDate;
        }
        insert newLeadBank;
        return newLeadBank.Id;
    }

    /**
     * @description Validates Lead Bank update access
     */
    private static void validateLeadBankAccess() {
        if (!Schema.sObjectType.Lead_Bank__c.isAccessible() || !Schema.sObjectType.Lead_Bank__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Lead Bank records.');
        }
    }

    /**
     * @description Validates Lead Bank create access
     */
    private static void validateLeadBankCreateAccess() {
        if (!Schema.sObjectType.Lead_Bank__c.isAccessible() || !Schema.sObjectType.Lead_Bank__c.isCreateable()) {
            throw new AuraHandledException('You do not have permission to create Lead Bank records.');
        }
    }
}