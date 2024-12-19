public with sharing class RI_QuickProposal {
	@AuraEnabled
	public static Id createAccount(Map<String, String> accountData) {
		System.debug(accountData);
		try {
			Id accountId;

			if (accountData.containsKey('AccountId') && isNotNullOrEmpty((String) accountData.get('AccountId'))) {
				accountId = (Id) accountData.get('AccountId');
			}

			if (!isNotNullOrEmpty(accountId)) {
				Account account = new Account();

				// Populate Account fields from the input map
				if (accountData.containsKey('Name') && isNotNullOrEmpty((String) accountData.get('Name'))) {
					account.Name = (String) accountData.get('Name');
				}
				if (
					accountData.containsKey('VRNA__First_Name__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__First_Name__c'))
				) {
					account.VRNA__First_Name__c = (String) accountData.get('VRNA__First_Name__c').trim();
				}
				if (
					accountData.containsKey('VRNA__Last_Name__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Last_Name__c'))
				) {
					account.VRNA__Last_Name__c = (String) accountData.get('VRNA__Last_Name__c').trim();
				}
				if (accountData.containsKey('Phone') && isNotNullOrEmpty((String) accountData.get('Phone'))) {
					account.Phone = (String) accountData.get('Phone').trim();
				}
				if (
					accountData.containsKey('VRNA__Cell_Phone__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Cell_Phone__c'))
				) {
					account.VRNA__Cell_Phone__c = (String) accountData.get('VRNA__Cell_Phone__c'.trim());
				}
				if (
					accountData.containsKey('VRNA__Email__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Email__c'))
				) {
					account.VRNA__Email__c = (String) accountData.get('VRNA__Email__c').trim();
				}
				if (
					accountData.containsKey('VRNA__Federal_TaxID__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Federal_TaxID__c'))
				) {
					account.VRNA__Federal_TaxID__c = (String) accountData.get('VRNA__Federal_TaxID__c').trim();
				}
				if (
					accountData.containsKey('VRNA__Date_Business_Started__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Date_Business_Started__c'))
				) {
					account.VRNA__Date_Business_Started__c = Date.valueOf(
						(String) accountData.get('VRNA__Date_Business_Started__c').trim()
					);
				}
				if (accountData.containsKey('Lob') && isNotNullOrEmpty((String) accountData.get('Lob'))) {
					account.RecordTypeId = (Id) getAccountRecordTypeIdForLOB((String) accountData.get('Lob').trim());
				}
				if (
					accountData.containsKey('VRNA__Account_Manager__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Account_Manager__c'))
				) {
					account.VRNA__Account_Manager__c = (Id) accountData.get('VRNA__Account_Manager__c').trim();
				}
				if (
					accountData.containsKey('ShippingStreet') &&
					isNotNullOrEmpty((String) accountData.get('ShippingStreet'))
				) {
					account.ShippingStreet = (String) accountData.get('ShippingStreet').trim();
					account.BillingStreet = (String) accountData.get('ShippingStreet').trim();
				}
				if (
					accountData.containsKey('ShippingCity') &&
					isNotNullOrEmpty((String) accountData.get('ShippingCity'))
				) {
					account.ShippingCity = (String) accountData.get('ShippingCity').trim();
					account.BillingCity = (String) accountData.get('ShippingCity').trim();
				}
				if (
					accountData.containsKey('ShippingStateCode') &&
					isNotNullOrEmpty((String) accountData.get('ShippingStateCode'))
				) {
					account.ShippingStateCode = (String) accountData.get('ShippingStateCode').trim();
					account.BillingStateCode = (String) accountData.get('ShippingStateCode').trim();
				}
				if (
					accountData.containsKey('ShippingPostalCode') &&
					isNotNullOrEmpty((String) accountData.get('ShippingPostalCode'))
				) {
					account.ShippingPostalCode = (String) accountData.get('ShippingPostalCode').trim();
					account.BillingPostalCode = (String) accountData.get('ShippingPostalCode').trim();
				}
				if (
					accountData.containsKey('Mailing_County__c') &&
					isNotNullOrEmpty((String) accountData.get('Mailing_County__c'))
				) {
					account.Mailing_County__c = (String) accountData.get('Mailing_County__c').trim();
				}
				if (
					accountData.containsKey('VRNA__Referral_Source__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Referral_Source__c'))
				) {
					account.VRNA__Referral_Source__c = (String) accountData.get('VRNA__Referral_Source__c').trim();
				}
				if (accountData.containsKey('Partner__c') && isNotNullOrEmpty((String) accountData.get('Partner__c'))) {
					account.Partner__c = (Id) accountData.get('Partner__c').trim();
				}

				insert account;

				accountId = account.Id;
			}

			VRNA__Policy__c policy = new VRNA__Policy__c();

			if (accountId != null) {
				policy.VRNA__Account__c = accountId;
				if (
					(accountData.containsKey('Lob') && isNotNullOrEmpty((String) accountData.get('Lob'))) ||
					(accountData.containsKey('AccountId') && isNotNullOrEmpty((String) accountData.get('AccountId')))
				) {
					policy.RecordTypeId = (Id) getPolicyRecordTypeIdForLOB((String) accountData.get('Lob'), accountId);
					policy.VRNA__Department__c = getLob((String) accountData.get('Lob').trim(), accountId);
				}
				policy.VRNA__Status__c = 'Pre-Qualification';
				if (
					accountData.containsKey('VRNA__Effective_Date__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Effective_Date__c'))
				) {
					policy.VRNA__Effective_Date__c = Date.valueOf(
						(String) accountData.get('VRNA__Effective_Date__c').trim()
					);
				}
				if (
					accountData.containsKey('VRNA__Target_Premium__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Target_Premium__c'))
				) {
					policy.VRNA__Target_Premium__c = Decimal.valueOf(
						(String) accountData.get('VRNA__Target_Premium__c').trim()
					);
				}
				if (
					accountData.containsKey('VRNA__Account_Manager__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Account_Manager__c'))
				) {
					policy.VRNA__Account_Manager__c = (Id) accountData.get('VRNA__Account_Manager__c').trim();
				}
				if (
					accountData.containsKey('VRNA__Policy_Type__c') &&
					isNotNullOrEmpty((String) accountData.get('VRNA__Policy_Type__c'))
				) {
					policy.VRNA__Policy_Type__c = (String) accountData.get('VRNA__Policy_Type__c').trim();
				}

				policy.VRNA__Primary_Producer__c = UserInfo.getUserId();

				insert policy;
			}

			if (policy != null && policy.Id != null) {
				return policy.Id;
			}
			return null;
		} catch (Exception e) {
			throw new AuraHandledException('Error creating account: ' + e.getMessage());
		}
	}

	public static Boolean isNotNullOrEmpty(String value) {
		return value != null && !String.isEmpty(value) && value != '';
	}

	@AuraEnabled
	public static string createQuote(Map<String, String> quoteData) {
		try {
			Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();

			if (
				quoteData.containsKey('Carrier_Name__c') && isNotNullOrEmpty((String) quoteData.get('Carrier_Name__c'))
			) {
				proposedCarrier.Carrier_Name__c = (Id) quoteData.get('Carrier_Name__c').trim();
			}
			if (quoteData.containsKey('Premium__c') && isNotNullOrEmpty((String) quoteData.get('Premium__c'))) {
				proposedCarrier.Premium__c = Decimal.valueOf((String) quoteData.get('Premium__c').trim());
			}
			if (
				quoteData.containsKey('Competitive_Quote_Flag__c') &&
				isNotNullOrEmpty((String) quoteData.get('Competitive_Quote_Flag__c'))
			) {
				proposedCarrier.Competitive_Quote_Flag__c = Boolean.valueOf(
					(String) quoteData.get('Competitive_Quote_Flag__c').trim()
				);
			}
			if (quoteData.containsKey('Policy__c') && isNotNullOrEmpty((String) quoteData.get('Policy__c'))) {
				proposedCarrier.Policy__c = (Id) quoteData.get('Policy__c').trim();
			}

			insert proposedCarrier;

			return proposedCarrier.Id;
		} catch (Exception e) {
			throw new AuraHandledException(e.getMessage());
		}
	}

	@AuraEnabled(cacheable=true)
	public static Id getPolicyRecordTypeIdForLOB(String lob, Id selectedAccountId) {
		String developerName;
		if (selectedAccountId != null) {
			lob = getLob(lob, selectedAccountId);
		}
		if (lob == 'Personal') {
			developerName = 'Prospective_PL';
		} else {
			developerName = 'Prospective_P_C';
		}
		RecordType rt = [
			SELECT Id
			FROM RecordType
			WHERE SObjectType = 'VRNA__Policy__c' AND DeveloperName = :developerName
			LIMIT 1
		];

		return rt != null ? rt.Id : null;
	}

	private static String getLob(String lob, Id selectedAccountId) {
		if (selectedAccountId != null) {
			Account account = [SELECT Id, Record_Type_Initial__c FROM Account WHERE Id = :selectedAccountId LIMIT 1];

			if (account != null) {
				if (account.Record_Type_Initial__c == 'Individual') {
					return 'Personal';
				} else {
					return 'Commercial';
				}
			}
		}
		return lob;
	}

	@AuraEnabled(cacheable=true)
	public static Id getAccountRecordTypeIdForLOB(String lob) {
		String developerName;
		if (lob == 'Personal') {
			developerName = 'Individual_Account_Suspect_Prospect';
		} else {
			developerName = 'Business_Account_Suspect_Prospect';
		}
		RecordType rt = [
			SELECT Id
			FROM RecordType
			WHERE SObjectType = 'Account' AND DeveloperName = :developerName
			LIMIT 1
		];

		return rt != null ? rt.Id : null;
	}

	@AuraEnabled(cacheable=true)
	public static List<Proposed_Carrier__c> getProposals(Id policyId) {
		// Check if policyId is not null or empty
		if (String.isEmpty(policyId)) {
			return new List<Proposed_Carrier__c>(); // Return an empty list if policyId is empty
		}

		// Query for Proposed Carriers related to a Policy (adjust as needed)
		List<Proposed_Carrier__c> proposals = [
			SELECT Id, Name, Carrier_Name__r.Name, Premium__c, Status__c
			FROM Proposed_Carrier__c
			WHERE Policy__c = :policyId
		]; // Adjust relationship and filters as needed

		return proposals;
	}
}