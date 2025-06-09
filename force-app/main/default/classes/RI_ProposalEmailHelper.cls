/**
 * @description Helper class for generating email preview for proposal
 * This class handles the creation and formatting of proposal emails, including
 * quote tables, coverage details, and document attachments.
 * 
 * @author            : Binod Mishra
 * @group             : Proposal Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
public with sharing class RI_ProposalEmailHelper {
	
	/** @description Default email template name for HTML content */
	private static final String DEFAULT_TEMPLATE_NAME = 'Proposed_Carrier_Email_Template';
	
	/** @description Default email template name for plain text content */
	private static final String DEFAULT_PLAIN_TEXT_TEMPLATE_NAME = 'Proposed_Carrier_Plain_Body';
	
	/** @description Placeholder for quotes section in email template */
	private static final String QUOTES_PLACEHOLDER = 'proposed-quotes';
	
	/** @description Placeholder for introductory text in email template */
	private static final String INTRO_PLACEHOLDER = 'introductory-placeholder-text';
	
	/** @description Placeholder for recommendation text in email template */
	private static final String RECOMMENDATION_PLACEHOLDER = 'recommendation-placeholder-text';
	
	/** @description HTML header for recommendation section */
	private static final String RECOMMENDATION_HEADER = '<p><b>Recommendation Summary</b></p>';
	
	/** @description HTML header for comments section */
	private static final String COMMENT_HEADER = '<b>Comment:</b>';
	
	/** @description Default introductory text for proposal emails */
	private static final String DEFAULT_INTRO_TEXT =
		'Thank you for trusting us with your insurance needs. ' +
		'I`m pleased to share the tailored insurance quote' +
		'  we`ve prepared for you, offering excellent coverage and value.';

	/**
	 * @description Generates an email preview for proposal
	 * @param selectedProposals List of selected proposal details
	 * @param additionalParams Additional parameters for email customization
	 * @param policyId ID of the policy
	 * @param contactId ID of the contact
	 * @param docIds Map of document IDs to include
	 * @return EmailMessage The generated email message
	 */
	@AuraEnabled
	public static EmailMessage generateEmailPreview(
		List<Map<String, String>> selectedProposals,
		List<Map<String, String>> additionalParams,
		String policyId,
		Id contactId,
		Map<String, List<String>> docIds
	) {
		return mergeTemplate(selectedProposals, additionalParams, policyId, contactId, docIds);
	}

	/**
	 * @description Merges template with proposal data to create email content
	 * @param selectedProposals List of selected proposal details
	 * @param additionalParams Additional parameters for email customization
	 * @param policyId ID of the policy
	 * @param contactId ID of the contact
	 * @param docIds Map of document IDs to include
	 * @return EmailMessage The merged email message
	 * @throws AuraHandledException If there's an error during template merging
	 */
	private static EmailMessage mergeTemplate(
		List<Map<String, String>> selectedProposals,
		List<Map<String, String>> additionalParams,
		Id policyId,
		Id contactId,
		Map<String, List<String>> docIds
	) {
		if (isInvalidInput(selectedProposals, additionalParams, policyId, contactId)) {
			return null;
		}
		EmailMessage emailMessage = new EmailMessage();
		try {
			// Fetch email template
			EmailTemplate defaultTemplate = fetchEmailTemplate(DEFAULT_TEMPLATE_NAME);

			if (defaultTemplate != null) {
				Messaging.SingleEmailMessage templateResult = Messaging.renderStoredEmailTemplate(
					defaultTemplate.Id,
					contactId,
					policyId
				);
				// Prepare email content
				emailMessage = prepareEmailMessage(templateResult, selectedProposals, additionalParams, docIds);
			}

			EmailTemplate defaultPlainTemplate = fetchEmailTemplate(DEFAULT_PLAIN_TEXT_TEMPLATE_NAME);

			if (defaultPlainTemplate != null) {
				Messaging.SingleEmailMessage plainRemplateResult = Messaging.renderStoredEmailTemplate(
					defaultPlainTemplate.Id,
					contactId,
					policyId
				);
				// Prepare email content
				emailMessage.plainBody = plainRemplateResult.getPlainTextBody();
			}

			// If no template is found, return the raw body
			return emailMessage;
		} catch (Exception e) {
			throw new AuraHandledException(e.getMessage());
		}
	}

	/**
	 * @description Validates input parameters for email generation
	 * @param selectedProposals List of selected proposal details
	 * @param additionalParams Additional parameters for email customization
	 * @param policyId ID of the policy
	 * @param contactId ID of the contact
	 * @return Boolean True if input is invalid
	 */
	private static Boolean isInvalidInput(
		List<Map<String, String>> selectedProposals,
		List<Map<String, String>> additionalParams,
		Id policyId,
		Id contactId
	) {
		return selectedProposals == null || selectedProposals.isEmpty() || policyId == null || contactId == null;
	}

	/**
	 * @description Fetches email template by developer name
	 * @param templateName Developer name of the template
	 * @return EmailTemplate The fetched email template
	 */
	private static EmailTemplate fetchEmailTemplate(String templateName) {
		return [
			SELECT Id, Markup
			FROM EmailTemplate
			WHERE DeveloperName = :templateName
			LIMIT 1
		];
	}

	/**
	 * @description Generates HTML table for quotes section
	 * @param proposals List of proposal details
	 * @param docIds Map of document IDs to include
	 * @return String HTML table string
	 */
	private static String generateQuoteTable(List<Map<String, String>> proposals, Map<String, List<String>> docIds) {
		// Table header
		String tableHeader =
			'<table role="presentation" style="background:#ffffff;width:100%;padding:10px;">' +
			'<thead>' +
			'<tr>' +
			'<th style="padding:10px;width:30%">Issuing Carrier</th>' +
			'<th style="padding:10px;text-align:center;width:15%">Premium</th>' +
			//'<th style="padding:10px;text-align:center;width:15%">Term (in months)</th>' +
			'<th style="padding:10px;text-align:center;width:45%">Coverage Details</th>' +
			'</tr>' +
			'</thead>' +
			'<tbody>';

		// Generate table rows
		String tableRows = generateTableRows(proposals, docIds);

		// Close table
		String tableFooter = '</tbody></table>';

		return tableHeader + tableRows + tableFooter;
	}

	/**
	 * @description Generates table rows for quotes section
	 * @param proposals List of proposal details
	 * @param docIds Map of document IDs to include
	 * @return String HTML table rows string
	 */
	private static String generateTableRows(List<Map<String, String>> proposals, Map<String, List<String>> docIds) {
		String tableRows = '';
		Integer totalCols = 3;
		Integer totalRows = 3;
		String tdStyle = 'style="border:1px solid #ddd;padding:10px;font-size:14px;text-align:left;"';
		String tdCenterStyle = 'style="border:1px solid #ddd;padding:10px;font-size:14px;text-align:center;"';

		for (Map<String, String> proposal : proposals) {
			tableRows +=
				'<tr>' +
				'<td ' +
				tdStyle +
				' rowspan="' +
				String.valueOf(totalRows) +
				'">' +
				(proposal.containsKey('CarrierName') && proposal.get('CarrierName') != null
					? String.valueOf(proposal.get('CarrierName'))
					: '') +
				'</td><td ' +
				tdCenterStyle +
				'>' +
				(proposal.containsKey('Premium__c') && proposal.get('Premium__c') != null
					? String.valueOf(proposal.get('Premium__c'))
					: '') +
				'</td><td ' +
				tdStyle +
				'>' +
				(proposal.containsKey('Id') && proposal.get('Id') != null
					? getCoverageOptionDetails(String.valueOf(proposal.get('Id')))
					: '') +
				'</td></tr>' +
				'<tr><td ' +
				tdStyle +
				' colspan="' +
				String.valueOf(totalCols - 1) +
				'">' +
				(proposal.containsKey('Comments__c') && proposal.get('Comments__c') != null
					? (proposal.get('Comments__c') != null
							? '<i>Comments: </i><br/>' + String.valueOf(proposal.get('Comments__c'))
							: '')
					: '') +
				'</td></tr>' +
				'<tr><td ' +
				tdStyle +
				'colspan="' +
				String.valueOf(totalCols - 1) +
				'">' +
				((docIds != null &&
					proposal.containsKey('Id') &&
					proposal.get('Id') != null &&
					docIds.containsKey(proposal.get('Id')) &&
					!docIds.get(proposal.get('Id')).isEmpty())
					? getDocumentDownloadUrls(
							docIds.get(proposal.get('Id')),
							proposal.containsKey('CarrierShortName') && proposal.get('CarrierShortName') != null
								? String.valueOf(proposal.get('CarrierShortName'))
								: 'Carrier'
					  )
					: 'No documents attached') +
				'</td></tr>' +
				'<tr><td colspan="' +
				String.valueOf(totalCols) +
				'" style="padding:5px"></td></tr>';
		}
		return tableRows;
	}

	/**
	 * @description Generates HTML list of document download URLs
	 * @param docIds List of document IDs
	 * @param carrierShortName Short name of the carrier
	 * @return String HTML string containing document links
	 * @throws Exception If there's an error creating download URLs
	 */
	private static String getDocumentDownloadUrls(List<String> docIds, String carrierShortName) {
		try {
			// Initialize the HTML string
			String htmlString = '<ul style="list-style-type: disc; margin: 0; padding-left: 20px;">';
			for (String docId : docIds) {
				Integer count = docIds.indexOf(docId) + 1;
				htmlString +=
					'<li><a href="' +
					getDocumentDownloadUrl(docId) +
					'" target="_blank">' +
					carrierShortName +
					' - Quote' +
					//count++ +
					'</a></li>';
			}
			htmlString += '</ul>';
			return htmlString;
		} catch (Exception e) {
			Logger.error('Error Creating Synergy file download URL: ' + e.getMessage());
			throw e;
		}
		finally{
			Logger.saveLog();
		}
	}

	/**
	 * @description Generates download URL for a document
	 * @param docId ID of the document
	 * @return String Download URL for the document
	 * @throws AuraHandledException If there's an error getting org settings
	 */
	public static String getDocumentDownloadUrl(String docId) {
		try {
			// Initialize the HTML string
			String link = '';
			Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
			if (settings != null) {
				String url = settings.Renegade_Base_URL__c + '/synergy/api/v1/public/files/download?encryptedDocId=';
				return url + RI_Utils.encryptString(docId).replace('+', '.').replace('/', '_').replace('=', '-');
			}
			throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
		} catch (Exception e) {
			Logger.error('Error Creating Synergy file download URL: ' + e.getMessage());
			throw e;
		}
		finally{
			Logger.saveLog();
		}
	}

	/**
	 * @description Gets introductory text from parameters or returns default
	 * @param additionalParams List of additional parameters
	 * @return String Introductory text
	 */
	private static String getIntroText(List<Map<String, String>> additionalParams) {
		if (additionalParams != null && !additionalParams.isEmpty()) {
			for (Map<String, String> param : additionalParams) {
				if (param.containsKey('introductoryComment') && param.get('introductoryComment') != '') {
					return String.valueOf(param.get('introductoryComment'));
				}
			}
		}
		return DEFAULT_INTRO_TEXT;
	}

	/**
	 * @description Gets recommendation text from parameters
	 * @param additionalParams List of additional parameters
	 * @return String Recommendation text
	 */
	private static String getRecommendationText(List<Map<String, String>> additionalParams) {
		if (additionalParams != null && !additionalParams.isEmpty()) {
			for (Map<String, String> param : additionalParams) {
				if (param.containsKey('recommendationText')) {
					return String.valueOf(param.get('recommendationText'));
				}
			}
		}
		return '';
	}

	/**
	 * @description Fetches coverage details for a proposal
	 * @param proposalID ID of the proposal
	 * @return String HTML string containing coverage details
	 */
	private static String getCoverageOptionDetails(String proposalID) {
		// Query the Proposed_Coverage__c records
		List<Proposed_Coverage__c> coverages = [
			SELECT Id, Coverage_Type__c, Coverage_Value__c, Value_Type__c
			FROM Proposed_Coverage__c
			WHERE Proposed_Carrier__c = :proposalID
			WITH USER_MODE
		];

		if (coverages.isEmpty()) {
			return '';
		}

		// Initialize the HTML string
		String htmlString = '<ul style="list-style-type: disc; margin: 0; padding-left: 20px;">';

		// Iterate through the coverages and build the list items
		for (Proposed_Coverage__c coverage : coverages) {
			String valueText = coverage.Coverage_Value__c != null ? String.valueOf(coverage.Coverage_Value__c) : '';

			// Check if the ValueType is percentage and append '%' if true
			if (coverage.Value_Type__c == 'Percentage') {
				valueText += '%';
			}

			htmlString += '<li>' + coverage.Coverage_Type__c + ' - ' + valueText + '</li>';
		}

		htmlString += '</ul>';
		return htmlString;
	}

	/**
	 * @description Prepares email message with merged content
	 * @param templateResult Rendered email template
	 * @param selectedProposals List of selected proposal details
	 * @param additionalParams Additional parameters for email customization
	 * @param docIds Map of document IDs to include
	 * @return EmailMessage The prepared email message
	 */
	private static EmailMessage prepareEmailMessage(
		Messaging.SingleEmailMessage templateResult,
		List<Map<String, String>> selectedProposals,
		List<Map<String, String>> additionalParams,
		Map<String, List<String>> docIds
	) {
		EmailMessage emailMessage = new EmailMessage();

		// Get base template content
		String formattedEmail = templateResult.getHtmlBody();

		// Generate quote table
		String quoteTable = generateQuoteTable(selectedProposals, docIds);

		// Get introductory and recommendation text
		String introText = getIntroText(additionalParams);
		String recommendationText = getRecommendationText(additionalParams);

		// Replace placeholders
		formattedEmail = formattedEmail
			.replace(QUOTES_PLACEHOLDER, quoteTable)
			.replace(INTRO_PLACEHOLDER, introText)
			.replace(RECOMMENDATION_PLACEHOLDER, recommendationText);

		// Set email message properties
		emailMessage.body = formattedEmail;
		emailMessage.subject = templateResult.getSubject();

		return emailMessage;
	}

	/**
	 * @description Inner class to hold email message details
	 */
	public class EmailMessage {
		/** @description HTML body of the email */
		@AuraEnabled
		public String body { get; set; }
		
		/** @description Subject of the email */
		@AuraEnabled
		public String subject { get; set; }
		
		/** @description Plain text body of the email */
		@AuraEnabled
		public String plainBody { get; set; }
	}

	/**
	 * @description Utility method to check if a string is not null or empty
	 * @param value String to check
	 * @return Boolean True if string is not null or empty
	 */
	private static Boolean isNotNullOrEmpty(String value) {
		return value != null && !String.isEmpty(value) && value != '';
	}
}
