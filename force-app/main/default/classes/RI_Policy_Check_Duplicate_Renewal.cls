public class RI_Policy_Check_Duplicate_Renewal {
	@AuraEnabled
	public static String checkPolicyAndRedirect(Id policyId) {
		VRNA__Policy__c policy = [
			SELECT Id, VRNA__Superseded_By__c, Superseded_By_Deep_Link__c
			FROM VRNA__Policy__c
			WHERE Id = :policyId
			LIMIT 1
		];
		if (policy.VRNA__Superseded_By__c != null) {
			// Return the ID or URL to navigate to the superseded policy
			return policy.Superseded_By_Deep_Link__c;
		} else {
			return null;
		}
	}
}