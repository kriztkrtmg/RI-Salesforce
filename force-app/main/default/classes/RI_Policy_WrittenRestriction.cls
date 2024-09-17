public with sharing class RI_Policy_WrittenRestriction {
	// Restrict policy update to written sold for agency billed if billing or payment is incomplete.
	public static String billingMessage = 'Please Insert Billing in order to proceed further.';
    public static String taskMessage = 'This policy has an open Payment Collection Pending task. Please ensure it is closed before moving to Written (Sold).';

	public static void handlePolicy(List<VRNA__Policy__c> newPolicies, Map<Id, VRNA__Policy__c> oldPolicyMap) {
		Map<Id, VRNA__Policy__c> policiesToCheck = new Map<Id, VRNA__Policy__c>();
		for (VRNA__Policy__c policy : newPolicies) {
            VRNA__Policy__c oldPolicy = oldPolicyMap.get(policy.Id);
			if (
                policy.VRNA__Status__c != oldPolicy.VRNA__Status__c &&
				policy.VRNA__Status__c == 'Written (Sold)' &&
				policy.VRNA__Billing_Type__c == 'Agency' &&
				policy.VRNA__Billing_Frequency__c == 'Annual'
			) {
				policiesToCheck.put(policy.Id, policy);
			}
		}
		/*
			Payment_Collection_Pending task is created only after some process in Billing record.
			So, first check Billing record and then confirm Payment_Collection_Pending task.
		*/
		if (!policiesToCheck.isEmpty()) {
			verifyPolicyContainsBilling(policiesToCheck);
		}
	}

	private static void verifyPolicyContainsBilling(Map<Id, VRNA__Policy__c> policiesToCheck) {
		Set<Id> policiesWithBilling = new Set<Id>();
		for (AcctSeed__Billing__c br : [
			SELECT Id, VRAS__Policy__c
			FROM AcctSeed__Billing__c
			WHERE VRAS__Policy__c IN :policiesToCheck.keySet()
		]) {
			policiesWithBilling.add(br.VRAS__Policy__c);
		}

		Map<Id, VRNA__Policy__c> validPoliciesToVerifyTask = new Map<Id, VRNA__Policy__c>();
		for (VRNA__Policy__c policy : policiesToCheck.values()) {
			if (policiesWithBilling.contains(policy.Id)) {
				validPoliciesToVerifyTask.put(policy.Id, policy);
			} else {
				policy.addError(billingMessage);
			}
		}

		if (!validPoliciesToVerifyTask.isEmpty()) {
			verifyPaymentCollectionPendingTask(validPoliciesToVerifyTask);
		}
	}

	private static void verifyPaymentCollectionPendingTask(Map<Id, VRNA__Policy__c> validPoliciesToVerifyTask) {
		Set<Id> validPoliciesForWrittenSold = new Set<Id>();
		for (Task pcp : [
			SELECT Id, WhatId
			FROM Task
			WHERE
				WhatId IN :validPoliciesToVerifyTask.keySet()
				AND RecordType.DeveloperName = 'Payment_Collection_Pending'
				AND Status = 'Completed'
		]) {
			validPoliciesForWrittenSold.add(pcp.WhatId);
		}

		for (VRNA__Policy__c policy : validPoliciesToVerifyTask.values()) {
			if (!validPoliciesForWrittenSold.contains(policy.Id)) {
				policy.addError(taskMessage);
			}
		}
	}
}