public with sharing class RI_Policy_CCV {
    
    // Declaring validation error message
    public static String valTaskErrorMessage = 'There is an open task associated with this policy. Please move the task to the correct policy before marking CCV.';
    public static String valTransactionErrorMessage = 'The policy shell contains billing transaction. Please contact renegade support.';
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
        
        /*
         	Search if there is billing or payable transactions.
         	Usually only checking billing will suffice but some policy doesn't have billing but have payable.
         */
        Set<Id> policiesWithTransaction = new Set<Id>();
        
        for (AcctSeed__Billing__c billing : [SELECT VRAS__Policy__c FROM AcctSeed__Billing__c WHERE VRAS__Policy__c IN :policyIds]){
            policiesWithTransaction.add(billing.VRAS__Policy__c);
        }
        
        for (AcctSeed__Account_Payable__c payable : [SELECT VRAS__Policy__c FROM AcctSeed__Account_Payable__c WHERE VRAS__Policy__c IN :policyIds]){
            policiesWithTransaction.add(payable.VRAS__Policy__c);
        }
        
        for (VRNA__Policy__c policy : policies) {
            if (policyIds.contains(policy.Id)) {
                if (policiesWithOpenTasks.contains(policy.Id)) {
                    // If open task found, then block the update.
                    policy.CCV_Policy__c = false; // Optionally, just to make sure CCV is false.
                    policy.addError(valTaskErrorMessage);
                } 
                else if (policiesWithTransaction.contains(policy.Id)){
                    // If billing transaction found, then block the update.
                    policy.CCV_Policy__c = false;
                    policy.addError(valTransactionErrorMessage);
                }
                else {
                    // All tasks are Audited/Completed or no tasks at all.
                    // No any billing or payable transactions.
                    processPolicyUpdate(policy);
                }
            }
        }
    }
    
    private static void processPolicyUpdate(VRNA__Policy__c policy){
        policy.CCV_Policy__c = true;
        if (String.isBlank(policy.VRNA__Policy_Number__c)){
            policy.VRNA__Policy_Number__c = 'CCV-';
        } else if (!policy.VRNA__Policy_Number__c.startsWith('CCV-')){
            policy.VRNA__Policy_Number__c = 'CCV-' + policy.VRNA__Policy_Number__c;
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