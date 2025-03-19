/**
 * @description Insurance Policy Categorization Utility
 * Handles the logic for categorizing auto and homeowners insurance policies
 */
public without sharing class RI_PolicyLimitCategorization {
	public static final String CATEGORY_STANDARD = 'Standard';
	public static final String CATEGORY_PREFERRED = 'Preferred';
	public static final String CATEGORY_NON_STANDARD = 'Non-Standard';
	public static final String CATEGORY_HIGH_NET_WORTH = 'High Net Worth';
	public static final String CATEGORY_MANUAL_UPDATE_REQUIRED = 'Manual Update Required';

	// Constants for Auto Policy limits
	public static final Decimal STANDARD_MIN_BI_EACH_PERSON = 50000;
	public static final Decimal STANDARD_MAX_BI_EACH_PERSON = 100000;
	public static final Decimal STANDARD_MIN_BI_EACH_ACCIDENT = 100000;
	public static final Decimal STANDARD_MAX_BI_EACH_ACCIDENT = 300000;
	public static final Decimal STANDARD_MIN_PROPERTY_DAMAGE = 50000;
	public static final Decimal STANDARD_MAX_PROPERTY_DAMAGE = 100000;

	public static final Decimal PREFERRED_MIN_BI_EACH_PERSON = 100000;
	public static final Decimal PREFERRED_MIN_BI_EACH_ACCIDENT = 300000;
	public static final Decimal PREFERRED_MIN_PROPERTY_DAMAGE = 100000;

	public static final Decimal HIGH_NET_WORTH_DWELLING_LIMIT = 1000000;
	public static final Integer DAYS_THRESHOLD_FOR_MANUAL_UPDATE = 7;

	/**
	 * Categorizes auto policies based on related coverage options for a specific set of policies.
	 * This overload is designed to work with batch processing.
	 */
	public static void categorizeAutoPolicies(List<VRNA__Policy__c> policies) {
		if (policies.isEmpty()) {
			return;
		}

		// Fetch related coverage options
		Map<Id, VRNA__PL_Coverage_Options__c> policyCoverages = new Map<Id, VRNA__PL_Coverage_Options__c>();

		for (VRNA__PL_Coverage_Options__c coverage : [
			SELECT
				Id,
				VRNA__Policy__c,
				VRNA__Bodily_Injury_Liability_Each_Person__c,
				VRNA__Bodily_Injury_Liability_Each_Accident__c,
				VRNA__Property_Damage_Liability__c
			FROM VRNA__PL_Coverage_Options__c
			WHERE VRNA__Policy__c IN :policies
			ORDER BY CreatedDate DESC
		]) {
			// Store only the latest coverage per policy
			if (!policyCoverages.containsKey(coverage.VRNA__Policy__c)) {
				policyCoverages.put(coverage.VRNA__Policy__c, coverage);
			}
		}

		List<VRNA__Policy__c> updatedPolicies = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : policies) {
			VRNA__PL_Coverage_Options__c coverage = policyCoverages.get(policy.Id);

			if (policyRequiresManualUpdate(policy, coverage)) {
				policy.Limit_Category__c = CATEGORY_MANUAL_UPDATE_REQUIRED;
				updatedPolicies.add(policy);
			} else if (coverage != null) {
				// Determine category based on coverage
				String category = determineAutoCategory(
					coverage.VRNA__Bodily_Injury_Liability_Each_Person__c,
					coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c,
					coverage.VRNA__Property_Damage_Liability__c
				);

				if (category != null) {
					policy.Limit_Category__c = category;
					updatedPolicies.add(policy);
				}
			}
		}

		if (!updatedPolicies.isEmpty()) {
			Database.update(updatedPolicies, false);
		}
	}

	/**
	 * Categorizes home policies based on related coverage options for a specific set of policies.
	 * This overload is designed to work with batch processing.
	 */
	public static void categorizeHomePolicies(List<VRNA__Policy__c> policies) {
		if (policies.isEmpty()) {
			return;
		}

		// Fetch related coverage options for dwelling limits
		Map<Id, VRNA__PL_Coverage_Options__c> policyCoverages = new Map<Id, VRNA__PL_Coverage_Options__c>();

		for (VRNA__PL_Coverage_Options__c coverage : [
			SELECT Id, VRNA__Policy__c, VRNA__Dwelling_LimitAmount__c
			FROM VRNA__PL_Coverage_Options__c
			WHERE VRNA__Policy__c IN :policies
			ORDER BY CreatedDate DESC
		]) {
			// Store only the latest coverage per policy
			if (!policyCoverages.containsKey(coverage.VRNA__Policy__c)) {
				policyCoverages.put(coverage.VRNA__Policy__c, coverage);
			}
		}

		List<VRNA__Policy__c> updatedPolicies = new List<VRNA__Policy__c>();

		for (VRNA__Policy__c policy : policies) {
			VRNA__PL_Coverage_Options__c coverage = policyCoverages.get(policy.Id);

			// If no related coverage exists OR requires manual update
			if (policyRequiresManualUpdate(policy, coverage)) {
				policy.Limit_Category__c = CATEGORY_MANUAL_UPDATE_REQUIRED;
				updatedPolicies.add(policy);
			} else if (
				coverage != null &&
				coverage.VRNA__Dwelling_LimitAmount__c != null &&
				coverage.VRNA__Dwelling_LimitAmount__c >= HIGH_NET_WORTH_DWELLING_LIMIT
			) {
				policy.Limit_Category__c = CATEGORY_HIGH_NET_WORTH;
				updatedPolicies.add(policy);
			}
		}

		if (!updatedPolicies.isEmpty()) {
			Database.update(updatedPolicies, false);
		}
	}

	/**
	 * Determines the auto policy category based on coverage limits.
	 */
	public static String determineAutoCategory(Decimal biEachPerson, Decimal biEachAccident, Decimal propertyDamage) {
		if (biEachPerson == null || biEachAccident == null || propertyDamage == null) {
			return null;
		}

		if (
			biEachPerson >= PREFERRED_MIN_BI_EACH_PERSON &&
			biEachAccident >= PREFERRED_MIN_BI_EACH_ACCIDENT &&
			propertyDamage >= PREFERRED_MIN_PROPERTY_DAMAGE
		) {
			return CATEGORY_PREFERRED;
		}

		if (
			biEachPerson >= STANDARD_MIN_BI_EACH_PERSON &&
			biEachPerson < STANDARD_MAX_BI_EACH_PERSON &&
			biEachAccident >= STANDARD_MIN_BI_EACH_ACCIDENT &&
			biEachAccident < STANDARD_MAX_BI_EACH_ACCIDENT &&
			propertyDamage >= STANDARD_MIN_PROPERTY_DAMAGE &&
			propertyDamage < STANDARD_MAX_PROPERTY_DAMAGE
		) {
			return CATEGORY_STANDARD;
		}

		return CATEGORY_NON_STANDARD;
	}

	/**
	 * Determines if a policy requires manual update.
	 */
	public static Boolean policyRequiresManualUpdate(VRNA__Policy__c policy, VRNA__PL_Coverage_Options__c coverage) {
		if (policy.VRNA__Date_First_Written__c == null) {
			return false;
		}

		Date cutoffDate = policy.VRNA__Date_First_Written__c.addDays(DAYS_THRESHOLD_FOR_MANUAL_UPDATE);

		// If today is past the cutoff date
		if (Date.today() > cutoffDate) {
			if (policy.VRNA__Policy_Type__c == 'Personal Auto') {
				// Check Auto-specific coverage fields
				return coverage == null ||
					(coverage.VRNA__Bodily_Injury_Liability_Each_Person__c == null ||
					coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c == null ||
					coverage.VRNA__Property_Damage_Liability__c == null);
			} else if (policy.VRNA__Policy_Type__c == 'Homeowners') {
				// Check Homeowners-specific coverage field
				return coverage == null || coverage.VRNA__Dwelling_LimitAmount__c == null;
			}
		}

		return false;
	}
}
