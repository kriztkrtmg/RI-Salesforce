public with sharing class RI_Policy_CCV {
    public static void handleCCVPolicy(List<VRNA__Policy__c> newPolicies, Map<Id, VRNA__Policy__c> oldPolicyMap) {
        
        // To avoid pmdCognitiveComplexity, created instance PolicyCheckContext.
        PolicyCheckContext context = new PolicyCheckContext(newPolicies, oldPolicyMap);

        categorizePolicies(context);
        
        // Blocking CCV to check true if any related tasks are open.
        // Allowing CCV to check true if related tasks are complete or no task at all.
        // Updating Policy Number with 'CCV-' prefix if policy is eligible for CCV checked to true.
        processPoliciesForTrue(context);
        
        // This is not necessarily needed but its good to have.
        // Removing prefix 'CCV-' from Policy Number if policy updates CCV to unchecked.
        processPoliciesForFalse(context);
    }

    private static void categorizePolicies(PolicyCheckContext context) {
        for (VRNA__Policy__c policy : context.newPolicies) {
            if (policy.CCV_Policy__c && !context.oldPolicyMap.get(policy.Id).CCV_Policy__c) {
                context.policyIdsToCheckForTrue.add(policy.Id);
            } else if (!policy.CCV_Policy__c && context.oldPolicyMap.get(policy.Id).CCV_Policy__c) {
                context.policyIdsToCheckForFalse.add(policy.Id);
            }
        }
    }

    private static void processPoliciesForTrue(PolicyCheckContext context) {
        if (context.policyIdsToCheckForTrue.isEmpty()) {
            return;
        }

        // Get open task count of policies
        List<AggregateResult> taskCounts = [
            SELECT WhatId, COUNT(Id) incomplete_task_count
            FROM Task
            WHERE WhatId IN :context.policyIdsToCheckForTrue AND Status NOT IN ('Audited', 'Completed')
            GROUP BY WhatId
        ];

        // Policies that have open tasks
        Set<Id> invalidPolicyIds = new Set<Id>();
        
        // Policies with tasks completed or no tasks at all
        Set<Id> validPolicyIds = new Set<Id>();

        for (AggregateResult aggresult : taskCounts) {
            if ((Integer) aggresult.get('incomplete_task_count') > 0) {
                invalidPolicyIds.add((Id) aggresult.get('WhatId'));
            } else {
                validPolicyIds.add((Id) aggresult.get('WhatId'));
            }
        }

        /*
         	This is needed if all the policies that comes from trigger have no tasks or completed tasks.
         	Because on such case, the aggregate query will have no result.
			As a result, validPolicyIds is also empty which should not be the case.
		*/

        for (Id policyId : context.policyIdsToCheckForTrue) {
            if (!invalidPolicyIds.contains(policyId) && !validPolicyIds.contains(policyId)) {
                validPolicyIds.add(policyId);
            }
        }

        applyCCVChanges(context.newPolicies, invalidPolicyIds, validPolicyIds);
    }

    private static void applyCCVChanges(List<VRNA__Policy__c> newPolicies, Set<Id> invalidPolicyIds, Set<Id> validPolicyIds) {
        for (VRNA__Policy__c policy : newPolicies) {
            if (invalidPolicyIds.contains(policy.Id)) {
                policy.CCV_Policy__c = false;
                policy.addError('There is an open task associated with this policy. Please move the task to the correct policy before marking CCV.');
            } else if (validPolicyIds.contains(policy.Id)) {
                policy.CCV_Policy__c = true;
                if (!policy.VRNA__Policy_Number__c.startsWith('CCV-')) {
                    policy.VRNA__Policy_Number__c = 'CCV-' + policy.VRNA__Policy_Number__c;
                }
            }
        }
    }

    private static void processPoliciesForFalse(PolicyCheckContext context) {
        if (context.policyIdsToCheckForFalse.isEmpty()) {
            return;
        }

        for (VRNA__Policy__c policy : context.newPolicies) {
            if (context.policyIdsToCheckForFalse.contains(policy.Id)) {
                policy.CCV_Policy__c = false;
                if (policy.VRNA__Policy_Number__c.startsWith('CCV-')) {
                    policy.VRNA__Policy_Number__c = policy.VRNA__Policy_Number__c.substring(4);
                }
            }
        }
    }

    private class PolicyCheckContext {
        List<VRNA__Policy__c> newPolicies;
        Map<Id, VRNA__Policy__c> oldPolicyMap;
        Set<Id> policyIdsToCheckForTrue = new Set<Id>();
        Set<Id> policyIdsToCheckForFalse = new Set<Id>();

        PolicyCheckContext(List<VRNA__Policy__c> newPolicies, Map<Id, VRNA__Policy__c> oldPolicyMap) {
            this.newPolicies = newPolicies;
            this.oldPolicyMap = oldPolicyMap;
        }
    }
}