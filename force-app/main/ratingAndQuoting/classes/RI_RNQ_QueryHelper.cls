@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_RNQ_QueryHelper {

	@AuraEnabled(cacheable=true)
	public static String getCarrierAttributeBaseQuery() {
		return 'SELECT Carrier__c, Carrier__r.Commission_Percentage__c, Rating__c, Additional_Qualifier_c__c, Appointed_LOBs__c, Rater_Available__c, State__c, Quoting_Carrier_Code__c' +
			' FROM Carrier_Attribute__c WHERE ';
	}

	@AuraEnabled
	public static List<Carrier_Attribute__c> fetchCarrierAttributes(RI_RNQ_CarrierAttributeDto filter, String query) {
		if (!Schema.sObjectType.Carrier_Attribute__c.isAccessible()) {
			throw new AuraHandledException('You don\'t have permission to access Carrier Attribute records.');
		}
		if (filter != null && String.isNotBlank(query)) {
			query = query + getFilterClauses(filter);
		}

		List<Carrier_Attribute__c> results = Database.query(query);
		return (List<Carrier_Attribute__c>) Security.stripInaccessible(AccessType.READABLE, results).getRecords();
	}

	// Appends Filter clauses in SOQL query string
	private static String getFilterClauses(RI_RNQ_CarrierAttributeDto filter) {
		List<String> clauses = new List<String>();

		if (String.isNotBlank(filter.stateCode)) {
			clauses.add('State__c = \'' + String.escapeSingleQuotes(filter.stateCode) + '\'');
		}

		if (String.isNotBlank(filter.policyType)) {
			clauses.add('Appointed_LOBs__c = \'' + String.escapeSingleQuotes(filter.policyType) + '\'');
		}

		if (filter.carrierCodes != null && !filter.carrierCodes.isEmpty()) {
			List<String> escapedCodes = new List<String>();
			for (String code : filter.carrierCodes) {
				escapedCodes.add('\'' + String.escapeSingleQuotes(code) + '\'');
			}
			clauses.add('Quoting_Carrier_Code__c IN (' + String.join(escapedCodes, ',') + ')');
		}

		if (String.isNotBlank(filter.policyDepartment)) {
			clauses.add(
				'Additional_Qualifier_c__c LIKE \'%' + String.escapeSingleQuotes(filter.policyDepartment) + '%\''
			);
		}

		if (filter.raterAvailable != null) {
			clauses.add('Rater_Available__c = ' + String.valueOf(filter.raterAvailable));
		}

		return String.join(clauses, ' AND ');
	}

	/**
	 * Retrives header label of first priority header of related lineOfBusiness
	 * @param lineOfBusiness - HOME/AUTO/FLOOD
	 * @return string header label
	 * This method is needed to fill Last_Stage__c value of Quote_Request__c record.
	 */
	public static String getFirstHeaderLabel(String lineOfBusiness) {
		Question_Display_Screen__mdt qds = null;
		try {
            if(Test.isRunningTest()) {
                qds = RI_TestUtility.createQuestionDisplayHeader(lineOfBusiness);
            } else {
                qds = [
					SELECT Label, Lob__c, Priority__c
					FROM Question_Display_Screen__mdt
					WHERE Lob__c = :lineOfBusiness
					ORDER BY Priority__c
					LIMIT 1
				];
            }
            return quoteLobMapper != null ? qds.Label : null;
        } catch (Exception e) {
            Logger.error('Error getting first header label: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
	}

	/**
	 * Retrives Property__c asset recordId from the Account
	 * @param accountId - Record Id of account
	 * @return recordId of Property__c asset for a Account if asset exists
	 */
	public static Id getPropertyAssetFromAccount(String accountId) {
		if (accountId == null) {
			return null;
		}
		try {
			Account account = [
				SELECT
					Id,
					ShippingStreet,
					ShippingPostalCode,
					ShippingStateCode
				FROM Account
				WHERE Id = :accountId
			];

			// Build propertyKey with null-safe string concatenation
			String street = account.ShippingStreet != null
				? account.ShippingStreet
				: '';
			String postal = account.ShippingPostalCode != null
				? account.ShippingPostalCode
				: '';
			String state = account.ShippingStateCode != null
				? account.ShippingStateCode
				: '';

			// generating propertyKey value to match with formula field Unique_Key__c
			String propertyKey = (street + postal + state).replace(' ', '');

			// SOQL query to Property__c object for Account__c & Unique_Key__c
			Property__c property = [
				SELECT Id, Account__c, Unique_Key__c
				FROM Property__c
				WHERE Account__c = :account.Id AND Unique_Key__c = :propertyKey
				ORDER BY CreatedDate DESC
				LIMIT 1
			];

            if (property != null) {
                return property.Id;
            }
		} catch (Exception e) {
			System.debug('Error in getPropertyAssetFromAccount: ' + e.getMessage());
		}
		return null;
	}
}
