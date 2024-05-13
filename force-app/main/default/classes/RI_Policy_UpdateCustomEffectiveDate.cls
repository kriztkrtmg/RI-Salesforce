public class RI_Policy_UpdateCustomEffectiveDate {
	public static void handleCustomEffectiveDate(
		List<VRNA__Policy__c> newPolicies,
		Map<Id, VRNA__Policy__c> oldPoliciesMap
	) {
		for (VRNA__Policy__c policy : newPolicies) {
			if (
				(Trigger.isUpdate &&
				policy.VRNA__Effective_Date__c != oldPoliciesMap.get(policy.Id).VRNA__Effective_Date__c) ||
				(Trigger.isInsert)
			) {
				// Update the Custom Effective Date field with the same value as Effective Date
				if (policy.VRNA__Effective_Date__c != null) {
					policy.Custom_Effective_Date__c = String.valueOf(policy.VRNA__Effective_Date__c);
				} else {
					policy.Custom_Effective_Date__c = null;
				}
			}
			// Additional condition to check if Custom Effective Date field is null
			// Value is null for policies which is added in db before Custom Effective Date field addition.
			else if (
				Trigger.isUpdate &&
				policy.Custom_Effective_Date__c == null &&
				policy.VRNA__Effective_Date__c != null
			) {
				// Update the Custom Effective Date field with the same value as Effective Date
				policy.Custom_Effective_Date__c = String.valueOf(policy.VRNA__Effective_Date__c);
			}
		}
	}
}