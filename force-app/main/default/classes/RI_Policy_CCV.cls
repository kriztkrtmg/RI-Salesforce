public with sharing class RI_Policy_CCV {
    
    // Declaring validation error message
    public static String valErrorMessage = 'There is an open task associated with this policy. Please move the task to the correct policy before marking CCV.';
    public static void handleCCVPolicy(List<VRNA__Policy__c> newPolicies, Map<Id, VRNA__Policy__c> oldPolicyMap) {
        
        // policyIds of policies where CCV is changed to True
        Set<Id> policyIdsToCheckForTrue = new Set<Id>();
        
        // policyIds of policies where CCV is changed to False
        Set<Id> policyIdsToCheckForFalse = new Set<Id>();
        
        for(VRNA__Policy__c policy : newPolicies) {
            VRNA__Policy__c oldPolicy = oldPolicyMap.get(policy.Id);
            if (policy.CCV_Policy__c != oldPolicy.CCV_Policy__c) {
                if (policy.CCV_Policy__c) {
                    policyIdsToCheckForTrue.add(policy.Id);
                } else {
                    policyIdsToCheckForFalse.add(policy.Id);
                }
            }
        }
        
        if (!policyIdsToCheckForTrue.isEmpty()) {
            processCCVPoliciesForTrue(newPolicies, policyIdsToCheckForTrue);
        }
        
        if (!policyIdsToCheckForFalse.isEmpty()) {
            processCCVPoliciesForFalse(newPolicies, policyIdsToCheckForFalse);
        }
    }

    /*
		Policies that are changing CCV to TRUE, we need to confirm if such policies have related open tasks.
		If any task is in open state, then block the update.
		If tasks are Audited/Completed or no tasks at all, then allow it to mark CCV TRUE.
	*/
    private static void processCCVPoliciesForTrue(List<VRNA__Policy__c> policies, Set<Id> policyIds) {
        
        // Search if there is open task
        Set<Id> policiesWithOpenTasks = new Map<Id, AggregateResult>([
            SELECT WhatId Id
            FROM Task
            WHERE WhatId IN :policyIds AND Status NOT IN ('Audited', 'Completed')
            GROUP BY WhatId
    	]).keySet();
        
        for (VRNA__Policy__c policy : policies) {
            if (policyIds.contains(policy.Id)) {
                if (policiesWithOpenTasks.contains(policy.Id)) {
                    // If open task found, then block the update.
                    policy.CCV_Policy__c = false; // Optionally, just to make sure CCV is false.
                    policy.addError(valErrorMessage);
                } else {
                    // All tasks are Audited/Completed or no tasks at all.
                    policy.CCV_Policy__c = true;
                    if (!policy.VRNA__Policy_Number__c.startsWith('CCV-')) {
                        policy.VRNA__Policy_Number__c = 'CCV-' + policy.VRNA__Policy_Number__c;
                    }
                }
            }
        }
    }

    /*
		This section is not necessarily needed, but its good to have.
		If by some request, CCV marked policy need to update into CCV FALSE,
			then remove 'CCV-' prefix from policy number if present.
	*/
    private static void processCCVPoliciesForFalse(List<VRNA__Policy__c> policies, Set<Id> policyIds) {

        for (VRNA__Policy__c policy : policies) {
            if (policyIds.contains(policy.Id)) {
                policy.CCV_Policy__c = false;
                if (policy.VRNA__Policy_Number__c.startsWith('CCV-')) {
                    policy.VRNA__Policy_Number__c = policy.VRNA__Policy_Number__c.substring(4);
                }
            } 
        }
    }
}