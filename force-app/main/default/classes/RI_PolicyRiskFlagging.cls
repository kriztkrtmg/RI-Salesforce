@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_PolicyRiskFlagging {
	/**
	 * Evaluates and flags payment-related risks for policies
	 * @param currentPolicies List of policies to evaluate
	 */
	public static void evaluateAndFlagPaymentRelatedRisk(List<VRNA__Policy__c> currentPolicies) {
		Map<Id, Id> currentToPriorPolicyIds = new Map<Id, Id>();

		// Filter policies that have prior expired policies and initial premium amounts
		for (VRNA__Policy__c policy : currentPolicies) {
			if (policy.VRNA__Prior_Expired_Policy__c != null && policy.VRNA__Initial_Premium_Amount__c != null) {
				currentToPriorPolicyIds.put(policy.Id, policy.VRNA__Prior_Expired_Policy__c);
			}
		}

		if (currentToPriorPolicyIds.isEmpty()) {
			return;
		}

		// Fetch necessary data
		Map<Id, VRNA__Policy__c> priorPoliciesMap = fetchPriorPolicies(currentToPriorPolicyIds.values());
		Map<Id, Boolean> priorPolicyHasPCH = fetchPCHRecords(priorPoliciesMap.keySet());

		// Process and update risk flags
		updatePaymentRelatedRiskFlags(currentPolicies, priorPoliciesMap, priorPolicyHasPCH);
	}

	/**
	 * Evaluates and flags engagement-related risks for policies
	 * @param currentPolicies List of policies to evaluate
	 */
	public static void evaluateAndFlagEngagementRelatedRisk(List<VRNA__Policy__c> currentPolicies) {
		Set<Id> accountIds = new Set<Id>();

		// Extract account IDs from policies
		for (VRNA__Policy__c policy : currentPolicies) {
			accountIds.add(policy.VRNA__Account__c);
		}

		// Return early if no account IDs found
		if (accountIds.isEmpty()) {
			return;
		}

		Map<Id, Account> accountsMap = fetchPoliciesRelatedAccounts(accountIds);
		Map<Id, List<Contact>> accountContactsMap = fetchAccountContactsMap(accountIds);
		updateEngagementRelatedRiskFlags(currentPolicies, accountsMap, accountContactsMap);
	}

	/**
	 * Evaluates and flags claims-related risks
	 * @param currentClaims List of claims to evaluate
	 */
	public static void evaluateAndFlagClaimsRelatedRisk(List<VRNA__Claims__c> currentClaims) {
		Set<Id> policyIds = new Set<Id>();

		// Extract policy IDs from claims
		for (VRNA__Claims__c claim : currentClaims) {
			if (claim.VRNA__Policy__c != null) {
				policyIds.add(claim.VRNA__Policy__c);
			}
		}

		if (policyIds.isEmpty()) {
			return;
		}

		// Fetch and process claims data
		Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims = fetchPoliciesToAllRelatedClaims(policyIds);
		Map<Id, VRNA__Policy__c> policiesMap = fetchClaimsRelatedPolicies(policiesToAllRelatedClaims.keySet());
		updateClaimsRelatedRiskFlags(policiesToAllRelatedClaims, policiesMap);
	}

	/**
	 * Fetches prior policies with required fields
	 * @param priorPolicyIds IDs of prior policies to fetch
	 * @return Map of policy IDs to policy records
	 */
	private static Map<Id, VRNA__Policy__c> fetchPriorPolicies(List<Id> priorPolicyIds) {
		return new Map<Id, VRNA__Policy__c>(
			[
				SELECT Id, VRNA__Current_Annual_Premium__c, Payment_Related_Risk__c
				FROM VRNA__Policy__c
				WHERE Id IN :priorPolicyIds
			]
		);
	}

	/**
	 * Fetches all claims related to given policies
	 * @param policyIds Set of policy IDs
	 * @return Map of policy IDs to lists of related claims
	 */
	private static Map<Id, List<VRNA__Claims__c>> fetchPoliciesToAllRelatedClaims(Set<Id> policyIds) {
		Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims = new Map<Id, List<VRNA__Claims__c>>();

		for (VRNA__Claims__c claim : [
			SELECT Id, VRNA__Policy__c, VRNA__Status__c
			FROM VRNA__Claims__c
			WHERE VRNA__Policy__c IN :policyIds
		]) {
			if (!policiesToAllRelatedClaims.containsKey(claim.VRNA__Policy__c)) {
				policiesToAllRelatedClaims.put(claim.VRNA__Policy__c, new List<VRNA__Claims__c>());
			}
			policiesToAllRelatedClaims.get(claim.VRNA__Policy__c).add(claim);
		}

		return policiesToAllRelatedClaims;
	}

	/**
	 * Fetches policies with claims-related risk fields
	 * @param policyIds Set of policy IDs
	 * @return Map of policy IDs to policy records
	 */
	private static Map<Id, VRNA__Policy__c> fetchClaimsRelatedPolicies(Set<Id> policyIds) {
		return new Map<Id, VRNA__Policy__c>(
			[
				SELECT Id, Claims_Related_Risk__c
				FROM VRNA__Policy__c
				WHERE Id IN :policyIds
			]
		);
	}

	/**
	 * Fetches accounts related to given policies
	 * @param accountIds Set of account IDs
	 * @return Map of account IDs to account records
	 */
	private static Map<Id, Account> fetchPoliciesRelatedAccounts(Set<Id> accountIds) {
		return new Map<Id, Account>(
			[
				SELECT Id, VRNA__Email__c, Phone
				FROM Account
				WHERE Id IN :accountIds
			]
		);
	}

	/**
	 * Fetches list of valid contacts (with both email and phone), related to given accounts
	 * @param accountIds Set of account IDs
	 * @return Map of account IDs to list of related valid contact records
	 */
	private static Map<Id, List<Contact>> fetchAccountContactsMap(Set<Id> accountIds) {
		Map<Id, List<Contact>> accountContactsMap = new Map<Id, List<Contact>>();

		for (Contact contact : [
			SELECT Id, AccountId, Email, Phone
			FROM Contact
			WHERE AccountId IN :accountIds AND Email != NULL AND Phone != NULL
		]) {
			if (!accountContactsMap.containsKey(contact.AccountId)) {
				accountContactsMap.put(contact.AccountId, new List<Contact>());
			}
			accountContactsMap.get(contact.AccountId).add(contact);
		}

		return accountContactsMap;
	}

	/**
	 * Fetches Policy Change History records for given policies
	 * @param policyIds Set of policy IDs
	 * @return Map of policy IDs to boolean indicating if PCH exists
	 */
	private static Map<Id, Boolean> fetchPCHRecords(Set<Id> policyIds) {
		Map<Id, Boolean> policyHasPCH = new Map<Id, Boolean>();

		for (VRNA__Change_Request_Endorsement__c pch : [
			SELECT VRNA__Policy__c
			FROM VRNA__Change_Request_Endorsement__c
			WHERE
				VRNA__Policy__c IN :policyIds
				AND VRNA__Type__c = 'Endorsement'
				AND VRNA__Status__c = 'Finished'
				AND VRNA__Is_Pushed__c = TRUE
		]) {
			policyHasPCH.put(pch.VRNA__Policy__c, true);
		}

		return policyHasPCH;
	}

	/**
	 * Updates payment-related risk flags on policies
	 * @param currentPolicies List of current policies
	 * @param priorPoliciesMap Map of prior policies
	 * @param priorPolicyHasPCH Map indicating if prior policies have PCH records
	 */
	private static void updatePaymentRelatedRiskFlags(
		List<VRNA__Policy__c> currentPolicies,
		Map<Id, VRNA__Policy__c> priorPoliciesMap,
		Map<Id, Boolean> priorPolicyHasPCH
	) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : currentPolicies) {
			VRNA__Policy__c priorPolicy = priorPoliciesMap.get(policy.VRNA__Prior_Expired_Policy__c);
			if (priorPolicy == null || priorPolicy.VRNA__Current_Annual_Premium__c == null) {
				continue;
			}

			Set<String> riskFlags = evaluatePaymentRelatedRiskFlags(policy, priorPolicy, priorPolicyHasPCH);
			String newRiskFlags = String.join(riskFlags, ';');

			if (newRiskFlags != priorPolicy.Payment_Related_Risk__c) {
				priorPolicy.Payment_Related_Risk__c = newRiskFlags;
				policiesToUpdate.add(priorPolicy);
			}
		}

		if (!policiesToUpdate.isEmpty()) {
			update policiesToUpdate;
		}
	}

	/**
	 * Evaluates payment-related risk flags for a policy
	 * @param policy Current policy
	 * @param priorPolicy Prior policy
	 * @param priorPolicyHasPCH Map indicating if prior policies have PCH records
	 * @return Set of risk flags
	 */
	private static Set<String> evaluatePaymentRelatedRiskFlags(
		VRNA__Policy__c policy,
		VRNA__Policy__c priorPolicy,
		Map<Id, Boolean> priorPolicyHasPCH
	) {
		Set<String> riskFlags = new Set<String>();

		// Maintain existing risk flags
		if (priorPolicy.Payment_Related_Risk__c != null) {
			riskFlags.addAll(priorPolicy.Payment_Related_Risk__c.split(';'));
		}

		// Calculate premium increase percentage
		Decimal premiumIncrease = 0;
		if (priorPolicy.VRNA__Current_Annual_Premium__c > 0) {
			premiumIncrease =
				((policy.VRNA__Initial_Premium_Amount__c - priorPolicy.VRNA__Current_Annual_Premium__c) /
				priorPolicy.VRNA__Current_Annual_Premium__c) * 100;
		}

		// Add risk flags based on conditions
		if (premiumIncrease >= 25) {
			riskFlags.add('Premium_Increase_Greater_Than_25');
		}

		if (premiumIncrease >= 15 && !priorPolicyHasPCH.containsKey(priorPolicy.Id)) {
			riskFlags.add('Premium_Increase_Without_Endorsement');
		}

		return riskFlags;
	}

	/**
	 * Updates claims-related risk flags on policies
	 * @param policiesToAllRelatedClaims Map of policies to their related claims
	 * @param policiesMap Map of policy IDs to policy records
	 */
	private static void updateClaimsRelatedRiskFlags(
		Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims,
		Map<Id, VRNA__Policy__c> policiesMap
	) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (Id policyId : policiesToAllRelatedClaims.keySet()) {
			VRNA__Policy__c policy = policiesMap.get(policyId);
			List<VRNA__Claims__c> relatedClaims = policiesToAllRelatedClaims.get(policyId);

			Set<String> riskFlags = evaluateClaimsRelatedRiskFlags(policy, relatedClaims);
			String newRiskFlags = String.join(new List<String>(riskFlags), ';');

			if (newRiskFlags != policy.Claims_Related_Risk__c) {
				policy.Claims_Related_Risk__c = newRiskFlags;
				policiesToUpdate.add(policy);
			}
		}

		if (!policiesToUpdate.isEmpty()) {
			update policiesToUpdate;
		}
	}

	/**
	 * Evaluates claims-related risk flags for a policy
	 * @param policy Policy to evaluate
	 * @param relatedClaims List of claims related to the policy
	 * @return Set of risk flags
	 */
	private static Set<String> evaluateClaimsRelatedRiskFlags(
		VRNA__Policy__c policy,
		List<VRNA__Claims__c> relatedClaims
	) {
		Set<String> riskFlags = new Set<String>();

		// Maintain existing risk flags
		if (policy.Claims_Related_Risk__c != null) {
			riskFlags.addAll(policy.Claims_Related_Risk__c.split(';'));
		}

		// Add risk flags based on conditions
		riskFlags.add('Recent_Claims_Filed');

		if (relatedClaims.size() > 1) {
			riskFlags.add('Multiple_Claims');
		}

		if (hasAnyOpenClaims(relatedClaims)) {
			riskFlags.add('Open_or_Unresolved_Claims');
		}

		return riskFlags;
	}

	/**
	 * Checks if any claims in the list have an 'Open' status
	 * @param relatedClaims List of claims to check
	 * @return True if any claim has 'Open' status, false otherwise
	 */
	private static Boolean hasAnyOpenClaims(List<VRNA__Claims__c> relatedClaims) {
		for (VRNA__Claims__c claim : relatedClaims) {
			if (claim.VRNA__Status__c == 'Open') {
				return true;
			}
		}
		return false;
	}
	/**
	 * Updates engagement-related risk flags on policies based on account data
	 * @param policies List of policies
	 * @param accountsMap Map of account IDs to account records
	 * @param accountContactsMap Map of account IDs to list of contacts
	 */
	private static void updateEngagementRelatedRiskFlags(
		List<VRNA__Policy__c> policies,
		Map<Id, Account> accountsMap,
		Map<Id, List<Contact>> accountContactsMap
	) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		// Loop through policies and flag engagement-related risks
		for (VRNA__Policy__c policy : policies) {
			Account account = accountsMap.get(policy.VRNA__Account__c);

			Set<String> riskFlags = evaluateEngagementRelatedRiskFlags(policy, account, accountContactsMap);
			String newRiskFlags = String.join(new List<String>(riskFlags), ';');

			// Update the policy only if the risk flags have changed
			if (newRiskFlags != policy.Engagement_Related_Risk__c) {
				policy.Engagement_Related_Risk__c = newRiskFlags;
				policiesToUpdate.add(policy);
			}
		}

		if (!policiesToUpdate.isEmpty()) {
			update policiesToUpdate;
		}
	}

	/**
	 * Evaluates engagement-related risk flags for a policy
	 * @param policy Policy to evaluate
	 * @param account account related to the policy
	 * @param accountContactsMap Map of account IDs to the list of contacts
	 * @return Set of risk flags
	 */
	private static Set<String> evaluateEngagementRelatedRiskFlags(
		VRNA__Policy__c policy,
		Account account,
		Map<Id, List<Contact>> accountContactsMap
	) {
		Set<String> riskFlags = new Set<String>();

		// Maintain existing risk flags
		if (policy.Engagement_Related_Risk__c != null) {
			riskFlags.addAll(policy.Engagement_Related_Risk__c.split(';'));
		}

		// Check for missing contact information
		if (account.VRNA__Email__c == null || account.Phone == null) {
			riskFlags.add('Missing_Contact_Information');
		}

		// Check if the account has any valid contacts
		if (
			accountContactsMap == null ||
			accountContactsMap.get(account.Id) == null ||
			accountContactsMap.get(account.Id).isEmpty()
		) {
			riskFlags.add('Missing_Contact_Information');
		}

		return riskFlags;
	}
}
