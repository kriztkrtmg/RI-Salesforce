@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_ProposedCarrier {
    public static String wonErrorMessage = 'This policy already has a Proposed Carrier with a Won status.';
    public static String proposalPolicyErrorMessage = 'At least one proposed carrier should be "Proposed to Insured" or "Won" or "Rejected by insured".';

    public static void execute(List<Proposed_Carrier__c> previous, List<Proposed_Carrier__c> current) {
        if (Trigger.isBefore) {
            if (Trigger.isInsert) {
                handleBeforeInsertOrUpdate(null, current);
            } else if (Trigger.isUpdate) {
                handleBeforeInsertOrUpdate(previous, current);
            }
        }
    }

    private static void handleBeforeInsertOrUpdate(List<Proposed_Carrier__c> history, List<Proposed_Carrier__c> newPC) {
        Set<Id> policyIdsToCheck = new Set<Id>();
        List<Proposed_Carrier__c> wonPC = new List<Proposed_Carrier__c>();
        Map<Id, Proposed_Carrier__c> oldPCMap = history != null ? new Map<Id, Proposed_Carrier__c>(history) : null;
        Map<Id, Proposed_Carrier__c> mapValuesToUpdatePolicy = new Map<Id, Proposed_Carrier__c>();

        for (Proposed_Carrier__c pc : newPC) {
            if (
                pc.Policy__c != null &&
                pc.Status__c == 'Won' &&
                (oldPCMap == null ||
                pc.Status__c != oldPCMap.get(pc.Id)?.Status__c)
            ) {
                policyIdsToCheck.add(pc.Policy__c);
                wonPC.add(pc);
            } else if (
                pc.Policy__c != null &&
                pc.Status__c == 'Won' &&
                (oldPCMap != null &&
                pc.Status__c == oldPCMap.get(pc.Id)?.Status__c &&
                (pc.Carrier_Name__c != oldPCMap.get(pc.Id)?.Carrier_Name__c ||
                pc.Premium__c != oldPCMap.get(pc.Id)?.Premium__c))
            ) {
                mapValuesToUpdatePolicy.put(pc.Policy__c, pc);
            }
        }

        if (!policyIdsToCheck.isEmpty()) {
            validateOneWonRecordPerPolicy(policyIdsToCheck, wonPC);
        }

        if (!mapValuesToUpdatePolicy.isEmpty()) {
            mapWonPCToPolicy(mapValuesToUpdatePolicy);
        }
    }

    private static void validateOneWonRecordPerPolicy(Set<Id> policyIdsToCheck, List<Proposed_Carrier__c> wonPC) {
        Set<Id> wonPolicyIds = new Set<Id>();
        if (!Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            return;
        }
        for (Proposed_Carrier__c existingWonPC : [
            SELECT Policy__c
            FROM Proposed_Carrier__c
            WHERE Policy__c IN :policyIdsToCheck AND Status__c = 'Won'
        ]) {
            wonPolicyIds.add(existingWonPC.Policy__c);
        }

        Map<Id, Proposed_Carrier__c> mapValuesToPolicy = new Map<Id, Proposed_Carrier__c>();
        for (Proposed_Carrier__c wpc : wonPC) {
            if (wonPolicyIds.contains(wpc.Policy__c)) {
                wpc.addError(wonErrorMessage);
            } else {
                mapValuesToPolicy.put(wpc.Policy__c, wpc);
            }
        }
        if (!mapValuesToPolicy.isEmpty()) {
            mapWonPCToPolicy(mapValuesToPolicy);
        }
    }

    private static void mapWonPCToPolicy(Map<Id, Proposed_Carrier__c> policiesWithWonPC) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        Set<String> policyRecordTypes = new Set<String>{ 'Prospective_PL', 'Prospective_P_C' };
        for (VRNA__Policy__c policy : [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE Id IN :policiesWithWonPC.keySet() AND RecordType.DeveloperName IN :policyRecordTypes
        ]) {
            Proposed_Carrier__c wonPC = policiesWithWonPC.get(policy.Id);
            policy.VRNA__Issuing_Carrier__c = wonPC.Carrier_Name__c;
            policy.VRNA__Initial_Premium_Amount__c = wonPC.Premium__c;
            policiesToUpdate.add(policy);
        }
        if (!policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
        }
    }

    public static void handleProposalPolicy(List<VRNA__Policy__c> newPolicies, Map<Id, VRNA__Policy__c> oldPolicyMap) {
        /*
         	To update the policy into proposal stage,
    		there must be at least one proposed carrier whose status is either
    		"Proposed to Insured" or "Won" or "Rejected by Insured".
    		This is applicable for PL and CL policies but not for child policies.
    	*/
        if (!Schema.sObjectType.RecordType.isAccessible()) {
            return;
        }
        Set<Id> policyIdsToCheck = new Set<Id>();
        List<VRNA__Policy__c> proposalPolicies = new List<VRNA__Policy__c>();
        Set<String> policyRecordTypes = new Set<String>{ 'Prospective_PL', 'Prospective_P_C' };
        Map<Id, String> recordTypeIdMap = new Map<Id, String>();
        for (RecordType rt : [
            SELECT Id, DeveloperName
            FROM RecordType
            WHERE SObjectType = 'VRNA__Policy__c' AND DeveloperName IN :policyRecordTypes
        ]) {
            recordTypeIdMap.put(rt.Id, rt.DeveloperName);
        }

        for (VRNA__Policy__c policy : newPolicies) {
            VRNA__Policy__c oldPolicy = oldPolicyMap.get(policy.Id);
            if (
                policy.VRNA__Status__c != oldPolicy.VRNA__Status__c &&
                policy.VRNA__Status__c == 'Proposal' &&
                recordTypeIdMap.containsKey(policy.RecordTypeId)
            ) {
                policyIdsToCheck.add(policy.Id);
                proposalPolicies.add(policy);
            }
        }

        if (!policyIdsToCheck.isEmpty()) {
            List<AggregateResult> results = [
                SELECT Policy__c
                FROM Proposed_Carrier__c
                WHERE
                    Policy__c IN :policyIdsToCheck
                    AND Status__c IN ('Won', 'Proposed to Insured', 'Rejected by Insured')
                GROUP BY Policy__c
            ];

            Set<Id> policiesValidForProposalStage = new Set<Id>();
            for (AggregateResult result : results) {
                policiesValidForProposalStage.add((Id) result.get('Policy__c'));
            }

            for (VRNA__Policy__c policy : proposalPolicies) {
                if (!policiesValidForProposalStage.contains(policy.Id)) {
                    policy.addError(proposalPolicyErrorMessage);
                }
            }
        }
    }
}
