/**
 * @description Utility class for generating and setting insured application URLs for accounts.
 * This class handles the creation of encrypted URLs that contain account and producer information
 * for the insured application. It supports both invocable method and direct call functionality.
 * 
 * @author            : Christopher Thokar
 * @group             : Account Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation, PMD.CognitiveComplexity, PMD.ExcessiveParameterList')
public with sharing class RI_Account_SetInsuredUrl {
	/** @description Set of fields to query from Account object */
	private static Set<String> fieldListForAccount = new Set<String>{
		'Id',
		'Name',
		'VRNA__First_Name__c',
		'VRNA__Last_Name__c',
		'VRNA__Email__c',
		'Phone',
		'VRNA__Primary_Producer__c',
		'VRNA__Primary_Producer__r.Name',
		'VRNA__Primary_Producer__r.Phone',
		'VRNA__Primary_Producer__r.Email',
		'VRNA__Account_Manager__c',
		'VRNA__Account_Manager__r.Name',
		'VRNA__Account_Manager__r.Phone',
		'VRNA__Account_Manager__r.Email',
		'OwnerId',
		'Owner.Name',
		'Owner.Phone',
		'Owner.Email',
		'Insured_App_Link__c'
	};

	/**
	 * @description Inner class to hold producer/agent contact details
	 */
	private class ProducerDetails {
		private String agentName;
		private String agentPhone;
		private String agentEmail;

		/**
		 * @description Constructor to initialize producer details
		 * @param name Producer/agent name
		 * @param phone Producer/agent phone number
		 * @param email Producer/agent email address
		 */
		private ProducerDetails(String name, String phone, String email) {
			this.agentName = name;
			this.agentPhone = phone;
			this.agentEmail = email;
		}
	}

	/**
	 * @description Invocable method to set insured URLs for multiple accounts
	 * Generates encrypted URLs containing account and producer information
	 * 
	 * @param accountIds List of Account IDs to process
	 * @example
	 * List<Id> accountIds = new List<Id>{'001000000000000'};
	 * RI_Account_SetInsuredUrl.setInsuredUrl(accountIds);
	 */
	@InvocableMethod
	public static void setInsuredUrl(List<Id> accountIds) {
		// Retrieve custom label value for base URL
		String baseUrl = Label.Insured_App_Base_URL;

		String accountIdStr = '';
		for (Id accId : accountIds) {
			if (accountIdStr != '') {
				accountIdStr += ',';
			}
			accountIdStr += '\'' + accId + '\'';
		}

		// Construct the query dynamically
		String query =
			'SELECT ' +
			String.join(fieldListForAccount, ',') +
			' FROM Account WHERE Id IN (' +
			accountIdStr +
			')';

		// Execute the query to get the Account record
		List<Account> accounts = Database.query(query);

		// List to hold accounts that need to be updated
		List<Account> accountsToUpdate = new List<Account>();
		List<RI_Log__c> logs = new List<RI_Log__c>();
		for (Account acc : accounts) {
			// Get the producer details from Account record
			ProducerDetails producerDetails = getProducerDetails(acc);

			// Construct metadata map
			Map<String, Object> metaData = new Map<String, Object>{
				'accountId' => acc.Id,
				'fullName' => acc.Name,
				'firstName' => acc.VRNA__First_Name__c,
				'lastName' => acc.VRNA__Last_Name__c,
				'email' => acc.VRNA__Email__c,
				'phone' => acc.Phone,
				'agent' => new Map<String, Object>{
					'agentName' => producerDetails.agentName,
					'agentPhone' => producerDetails.agentPhone,
					'agentEmail' => producerDetails.agentEmail
				}
			};

			// Serialize metadata and encrypt it
			String plainText = JSON.serialize(metaData);
			String encryptedString = RI_Utils.encryptString(plainText);

			// Convert the encrypted string to URL-safe format
			String encryptedStringClean = convertToUrlSafe(encryptedString);

			// Build the full URL
			String fullUrl = (baseUrl != null && encryptedStringClean != null) ? baseUrl + encryptedStringClean : null;

			// Update Account if the fullUrl have Value
			if (fullUrl != null) {
				acc.Insured_App_Link__c = fullUrl;
				accountsToUpdate.add(acc);
				logs.add(setRILog(acc.Id, fullUrl, 'Success', acc.VRNA__Email__c));
			} else {
				System.debug('Base URL or encrypted string is null, skipping update.');
				logs.add(setRILog(acc.Id, fullUrl, 'Failed', acc.VRNA__Email__c));
			}
		}
		// Perform DML update outside the loop
		if (!accountsToUpdate.isEmpty()) {
			try {
				update accountsToUpdate;
				System.debug('Accounts updated with Insured URLs.');
			} catch (DmlException e) {
				System.debug('Error updating Accounts: ' + e.getMessage());
			}
			if (!logs.isEmpty()) {
				insert logs;
			}
		}
	}

	/**
	 * @description Converts an encrypted string to URL-safe format
	 * @param result The encrypted string to convert
	 * @return String URL-safe version of the encrypted string
	 */
	private static String convertToUrlSafe(String result) {
		result = result.replace('+', '.');
		result = result.replace('/', '_');
		result = result.replace('=', '-');
		return result;
	}

	/**
	 * @description Retrieves producer details from an Account record
	 * Checks Primary Producer, Account Manager, and Owner in that order
	 * 
	 * @param acc The Account record to get producer details from
	 * @return ProducerDetails Object containing producer contact information
	 */
	private static ProducerDetails getProducerDetails(Account acc) {
		List<String> producerDetails = new List<String>();
		if (acc.VRNA__Primary_Producer__c != null) {
			return new ProducerDetails(
				getValue(acc.VRNA__Primary_Producer__r.Name),
				getValue(acc.VRNA__Primary_Producer__r.Phone),
				getValue(acc.VRNA__Primary_Producer__r.Email)
			);
		} else if (acc.VRNA__Account_Manager__c != null) {
			return new ProducerDetails(
				getValue(acc.VRNA__Account_Manager__r.Name),
				getValue(acc.VRNA__Account_Manager__r.Phone),
				getValue(acc.VRNA__Account_Manager__r.Email)
			);
		} else {
			return new ProducerDetails(getValue(acc.Owner.Name), getValue(acc.Owner.Phone), getValue(acc.Owner.Email));
		}
	}

	/**
	 * @description Utility method to safely handle null values
	 * @param val The string value to check
	 * @return String The input value or null if input is null
	 */
	private static String getValue(String val) {
		return val != null ? val : null;
	}

	/**
	 * @description Creates a log record for URL generation
	 * @param accountId The ID of the Account being processed
	 * @param url The generated URL
	 * @param status The status of the URL generation
	 * @param email The email address associated with the Account
	 * @return RI_Log__c The created log record
	 */
	private static RI_Log__c setRILog(Id accountId, String url, String status, String email) {
		return new RI_LoggingBuilder()
			.setAction('Insured App/Service Request URL Generated')
			.setStatus(status)
			.setDescription('Insured URL: ' + url + ' to email: ' + email)
			.setNumberOfRecords(1)
			.setOwnerId(UserInfo.getUserId())
			.setUser(UserInfo.getUserId())
			.setRecordId(accountId)
			.setAccount(accountId)
			.setSObjectType('Account')
			.build();
	}
}
