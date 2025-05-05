/**
 * Batch class to update customer segmentation fields on Account records.
 * Calculates average premium, policy density, cross-sell count, and lifetime value.
 */
public class RI_CustomerSegmentationScheduler implements Database.Batchable<SObject>, Database.Stateful, Schedulable {
	// Variables to store total values across all accounts for averaging
	Decimal totalRetentionYears = 0;
	Decimal totalPremiums = 0;
	Integer totalAccounts = 0;
	List<Account> finalAccountsToUpdate = new List<Account>();
	private static final Decimal AGENCY_COMMISSION = 0.1064;

	/**
	 * Prepares the query to fetch Accounts with active policies.
	 */
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		System.debug('Batch Start - Preparing query to retrieve Account records');

		// Query Accounts with either CL (Commercial Lines) or PL (Personal Lines) policies in force
		return Database.getQueryLocator(
			[
				SELECT Id, Customer_Segmentation_Cross_Sell_Count__c
				FROM Account
				WHERE
					(VRNA__Total_In_Force_CL_Policies__c > 0
					OR VRNA__Total_In_Force_PL_Policies__c > 0
					OR VRNA__Total_In_Force_LOBs__c > 0)
					AND RecordType.DeveloperName IN ('Individual_Account_Customer', 'Business_Account_Customer')
			]
		);
	}

	/**
	 * Processes a batch of Accounts at a time.
	 */
	public void execute(Database.BatchableContext batchableContext, List<SObject> scope) {
		System.debug('Executing batch chunk - scope size: ' + scope.size());

		// Convert scope to Map<Id, Account> for easier lookup
		Map<Id, Account> accountMap = new Map<Id, Account>((List<Account>) scope);

		// Retrieve policies marked as Cross-Sell
		Map<Id, List<VRNA__Policy__c>> crossSellPolicyMap = getCrossSellPolicies(accountMap.keySet());

		// Group active policies by Account and Policy Number
		Map<Id, List<VRNA__Policy__c>> policies = groupPoliciesByAccount(getAssociatedPolicies(accountMap.keySet()));

		// Process each account
		processAccount(accountMap, policies, crossSellPolicyMap);
	}

	/**
	 * Returns all active policies for given Accounts.
	 */
	private List<VRNA__Policy__c> getAssociatedPolicies(Set<Id> accountIds) {
		return [
			SELECT
				Id,
				VRNA__Account__c,
				VRNA__Annualized_Premium__c,
				VRNA__Effective_Date__c,
				VRNA__Expiration_Date__c,
				VRNA__Date_First_Written__c,
				VRNA__Policy_Number__c,
				RecordType.Name,
				VRNA__Status__c,
				Policy_Term__c
			FROM VRNA__Policy__c
			WHERE
				VRNA__Account__c IN :accountIds
				AND RecordType.Name LIKE '%Written%'
				AND VRNA__Status__c IN ('New', 'Renewal', 'Expired', 'Pending Cancellation')
				AND VRNA__Effective_Date__c != NULL
				AND VRNA__Expiration_Date__c != NULL
				AND VRNA__Date_First_Written__c != NULL
				AND VRNA__Policy_Number__c != NULL
				AND VRNA__LOBs_Parent_Policy__c = NULL
				AND CCV_Policy__c = FALSE
		];
	}

	/**
	 * Returns cross-sell policies mapped by Account Id.
	 */
	private Map<Id, List<VRNA__Policy__c>> getCrossSellPolicies(Set<Id> accountIds) {
		Map<Id, List<VRNA__Policy__c>> crossSellMap = new Map<Id, List<VRNA__Policy__c>>();
		List<VRNA__Policy__c> crossSellPolicies = [
			SELECT
				Id,
				VRNA__Account__c,
				VRNA__Annualized_Premium__c,
				VRNA__Effective_Date__c,
				VRNA__Expiration_Date__c,
				VRNA__Date_First_Written__c,
				VRNA__Policy_Number__c,
				RecordType.Name,
				VRNA__Status__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c IN :accountIds AND Cross_Sell__c = TRUE
		];

		// Group cross-sell policies by account
		for (VRNA__Policy__c policy : crossSellPolicies) {
			if (!crossSellMap.containsKey(policy.VRNA__Account__c)) {
				crossSellMap.put(policy.VRNA__Account__c, new List<VRNA__Policy__c>());
			}
			crossSellMap.get(policy.VRNA__Account__c).add(policy);
		}
		return crossSellMap;
	}

	/**
	 * Groups active policies by Account and then by Policy Number.
	 */
	private Map<Id, List<VRNA__Policy__c>> groupPoliciesByAccount(List<VRNA__Policy__c> policies) {
		Map<Id, List<VRNA__Policy__c>> accountVsPolicies = new Map<Id, List<VRNA__Policy__c>>();

		for (VRNA__Policy__c policy : policies) {
			if (!accountVsPolicies.containsKey(policy.VRNA__Account__c)) {
				accountVsPolicies.put(policy.VRNA__Account__c, new List<VRNA__Policy__c>());
			}
			accountVsPolicies.get(policy.VRNA__Account__c).add(policy);
		}
		return accountVsPolicies;
	}

	/**
	 * Processes accounts and calculates segmentation fields.
	 */
	private void processAccount(
		Map<Id, Account> accountMap,
		Map<Id, List<VRNA__Policy__c>> groupedPolicies,
		Map<Id, List<VRNA__Policy__c>> crossSellPolicyMap
	) {
		for (Id accountId : groupedPolicies.keySet()) {
			List<VRNA__Policy__c> policyGroups = groupedPolicies.get(accountId);
			Decimal totalYears = 0;
			Decimal totalPremium = 0;
			Integer policyCount = 0;

			// Calculate metrics for each policy group
			PolicyMetrics metrics = calculatePolicyMetrics(policyGroups);
			totalYears = metrics.retentionYears;
			totalPremium = metrics.totalPremium;
			policyCount = metrics.policyCount;

			totalRetentionYears += totalYears;
			totalAccounts++;

			totalPremiums += totalPremium;

			// Update account fields
			Account acc = accountMap.get(accountId);
			acc.Customer_Segmentation_Annual_Premium__c = totalPremium.setScale(2);
			acc.Customer_Segmentation_Policy_Density__c = policyCount;
			acc.Customer_Segmentation_Cross_Sell_Count__c = crossSellPolicyMap.containsKey(accountId)
				? crossSellPolicyMap.get(accountId).size()
				: 0;

			finalAccountsToUpdate.add(acc);
		}
	}

	/**
	 * Calculates retention years and total premium from policies.
	 */
	private PolicyMetrics calculatePolicyMetrics(List<VRNA__Policy__c> policies) {
		Date earliestWritten = null;
		Date latestExpiration = null;
		Decimal totalPremium = 0;
		Integer validPolicies = 0;

		for (VRNA__Policy__c p : policies) {
			earliestWritten = getEarlierDate(earliestWritten, p.VRNA__Date_First_Written__c);
			latestExpiration = getLaterDate(latestExpiration, p.VRNA__Expiration_Date__c);

			if (p.VRNA__Annualized_Premium__c != null) {
				totalPremium += calculateTotalPremium(p);
				validPolicies++;
			}
		}

		Decimal retentionYears = (earliestWritten != null &&
			latestExpiration != null)
			? Decimal.valueOf(earliestWritten.daysBetween(latestExpiration)) / 365
			: 0;

		Decimal averagePremium = validPolicies > 0 ? totalPremium / validPolicies : 0;

		return new PolicyMetrics(retentionYears, averagePremium, validPolicies);
	}

	/**
	 * Helper to calculate total premium from policies.
	 */
	private Decimal calculateTotalPremium(VRNA__Policy__c policy) {
		if (policy.Policy_Term__c != null && policy.Policy_Term__c != '' && policy.Policy_Term__c != 'Other') {
			try {
				Integer policyTerm = Integer.valueOf(policy.Policy_Term__c);
				if (policyTerm > 0) {
					return (policy.VRNA__Annualized_Premium__c / policyTerm) * 12;
				}
			} catch (Exception ex) {
				Logger.error('Error while parsing policy term: ' + ex.getMessage());
			}
		}
		return policy.VRNA__Annualized_Premium__c;
	}

	/**
	 * Helper to get the earlier of two dates.
	 */
	private Date getEarlierDate(Date earliest, Date candidate) {
		return (candidate != null && (earliest == null || candidate < earliest)) ? candidate : earliest;
	}

	/**
	 * Helper to get the later of two dates.
	 */
	private Date getLaterDate(Date latest, Date candidate) {
		return (candidate != null && (latest == null || candidate > latest)) ? candidate : latest;
	}

	/**
	 * Class to hold policy metrics.
	 */
	private class PolicyMetrics {
		public Decimal retentionYears;
		public Decimal totalPremium;
		public Integer policyCount;

		public PolicyMetrics(Decimal retentionYears, Decimal totalPremium, Integer policyCount) {
			this.retentionYears = retentionYears;
			this.totalPremium = totalPremium;
			this.policyCount = policyCount;
		}
	}

	/**
	 * Called once all batches are finished. Calculates and updates final fields.
	 */
	public void finish(Database.BatchableContext batchableContext) {
		System.debug('Batch Finish - Total Accounts Processed: ' + totalAccounts);

		if (totalAccounts == 0 || totalPremiums == 0) {
			return;
		}

		Decimal averageRetentionPeriod = calculateAverageRetentionPeriod();
		Decimal averageTotalPremium = calculateAverageTotalPremium();

		logAverages(averageRetentionPeriod, averageTotalPremium);
		updateAccounts(averageRetentionPeriod);

		// Perform DML update for accounts
		if (!finalAccountsToUpdate.isEmpty()) {
			List<Database.SaveResult> results = Database.update(finalAccountsToUpdate, false);
			logResults(results);
		} else {
			logger.warn('No account to update');
		}

		Logger.saveLog();
	}

	private void logResults(List<Database.SaveResult> results) {
		for (Database.SaveResult result : results) {
			if (!result.isSuccess()) {
				Logger.error('Failed to update record. Errors: ' + result.getErrors());
			}
		}
	}

	/**
	 * Calculates average retention period.
	 */
	private Decimal calculateAverageRetentionPeriod() {
		return totalRetentionYears / totalAccounts;
	}

	/**
	 * Calculates average total premium.
	 */
	private Decimal calculateAverageTotalPremium() {
		return totalPremiums / totalAccounts;
	}

	/**
	 * Logs calculated averages.
	 */
	private void logAverages(Decimal averageRetentionPeriod, Decimal averageTotalPremium) {
		Logger.info(
			'Total Retention Years: ' +
				totalRetentionYears +
				' Average Retention Period: ' +
				averageRetentionPeriod +
				', Average Total Premium: ' +
				averageTotalPremium
		);
	}

	/**
	 * Updates each account with calculated segmentation values.
	 */
	private void updateAccounts(Decimal averageRetentionPeriod) {
		for (Account acc : finalAccountsToUpdate) {
			Decimal avgPremium = acc.Customer_Segmentation_Annual_Premium__c != null
				? acc.Customer_Segmentation_Annual_Premium__c
				: 0;
			Decimal policyDensity = acc.Customer_Segmentation_Policy_Density__c != null
				? acc.Customer_Segmentation_Policy_Density__c
				: 0;

			Decimal ltv = calculateLifeTimeValue(avgPremium, averageRetentionPeriod);
			String policyDensityCategory = getCategory(policyDensity);
			String crossSellCategory = getCategory(acc.Customer_Segmentation_Cross_Sell_Count__c);

			acc.Customer_Segmentation_Life_Time_Value__c = ltv.setScale(2);
			acc.Customer_Segmentation_PolicyDensity_Cate__c = policyDensityCategory;
			acc.Customer_Segmentation_Crosssell_Category__c = crossSellCategory;
		}
	}

	/**
	 * Calculates Lifetime Value (LTV) based on premium and retention.
	 */
	private Decimal calculateLifeTimeValue(Decimal avgPremium, Decimal averageRetentionPeriod) {
		return avgPremium * averageRetentionPeriod * AGENCY_COMMISSION;
	}

	/**
	 * Categorizes based on the number.
	 */
	private String getCategory(Decimal policyDensity) {
		if (policyDensity >= 4) {
			return 'High';
		} else if (policyDensity >= 2) {
			return 'Moderate';
		}
		return 'Low';
	}

	// Schedulable method
	public void execute(SchedulableContext sc) {
		try {
			RI_CustomerSegmentationScheduler batch = new RI_CustomerSegmentationScheduler();
			Database.executeBatch(batch, 200);
		} catch (Exception e) {
			Logger.error(e.getMessage());
			Logger.saveLog();
		}
	}
}
