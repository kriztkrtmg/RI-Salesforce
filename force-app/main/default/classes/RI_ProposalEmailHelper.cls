/**
 * @description       : Helper class for generating email preview for proposal
 * @author            : Binod
 * @last modified on  : 12-15-2024
 **/
@SuppressWarnings(
    'PMD.ExcessiveParameterList, PMD.CognitiveComplexity, PMD.CyclomaticComplexity, PMD.NcssMethodCount, PMD.ApexCRUDViolation, PMD.StdCyclomaticComplexity, PMD.ApexDoc'
)
public with sharing class RI_ProposalEmailHelper {
    private static final String DEFAULT_TEMPLATE_NAME = 'Proposed_Carrier_Email_Template';
    private static final String DEFAULT_PLAIN_TEXT_TEMPLATE_NAME = 'Proposed_Carrier_Plain_Body';
    private static final String QUOTES_PLACEHOLDER = 'proposed-quotes';
    private static final String INTRO_PLACEHOLDER = 'introductory-placeholder-text';
    private static final String RECOMMENDATION_PLACEHOLDER = 'recommendation-placeholder-text';
    private static final String RECOMMENDATION_HEADER = '<p><b>Recommendation Summary</b></p>';
    private static final String COMMENT_HEADER = '<b>Comment:</b>';
    private static final String DEFAULT_INTRO_TEXT =
        'Thank you for trusting us with your insurance needs. ' +
        'I`m pleased to share the tailored insurance quote' +
        '  we`ve prepared for you, offering excellent coverage and value.';

    /**
     * Generates email preview for proposals grouped by policy.
     * Uses the oldest policy (by CreatedDate) for email template merge fields.
     * @param selectedProposals Flat list of proposal row maps (must include Policy__c key)
     * @param additionalParams Additional parameters (intro text, recommendation, etc.)
     * @param policiesAndProposals Map of policyId -> list of proposalIds for grouping
     * @param contactId The contact ID
     * @param docIds Map of proposalId -> list of document IDs
     * @return EmailMessage with merged HTML body, subject, and plain text body
     */
    @AuraEnabled
    public static EmailMessage generateEmailPreview(
        List<Map<String, String>> selectedProposals,
        List<Map<String, String>> additionalParams,
        Map<String, List<String>> policiesAndProposals,
        Id contactId,
        Map<String, List<String>> docIds
    ) {
        return mergeTemplate(selectedProposals, additionalParams, policiesAndProposals, contactId, docIds);
    }

    private static EmailMessage mergeTemplate(
        List<Map<String, String>> selectedProposals,
        List<Map<String, String>> additionalParams,
        Map<String, List<String>> policiesAndProposals,
        Id contactId,
        Map<String, List<String>> docIds
    ) {
        if (
            selectedProposals == null ||
            selectedProposals.isEmpty() ||
            policiesAndProposals == null ||
            policiesAndProposals.isEmpty() ||
            contactId == null
        ) {
            return null;
        }

        // Determine the oldest policy (by CreatedDate) for email template merge
        Id primaryPolicyId = getOldestPolicyId(policiesAndProposals.keySet());
        if (primaryPolicyId == null) {
            return null;
        }

        EmailMessage emailMessage = new EmailMessage();
        try {
            EmailTemplate defaultTemplate = fetchEmailTemplate(DEFAULT_TEMPLATE_NAME);

            if (defaultTemplate != null) {
                Messaging.SingleEmailMessage templateResult = Messaging.renderStoredEmailTemplate(
                    defaultTemplate.Id,
                    contactId,
                    primaryPolicyId
                );
                emailMessage = prepareEmailMessage(
                    templateResult,
                    selectedProposals,
                    additionalParams,
                    policiesAndProposals,
                    docIds
                );
            }

            EmailTemplate defaultPlainTemplate = fetchEmailTemplate(DEFAULT_PLAIN_TEXT_TEMPLATE_NAME);

            if (defaultPlainTemplate != null) {
                Messaging.SingleEmailMessage plainRemplateResult = Messaging.renderStoredEmailTemplate(
                    defaultPlainTemplate.Id,
                    contactId,
                    primaryPolicyId
                );
                emailMessage.plainBody = plainRemplateResult.getPlainTextBody();
            }

            return emailMessage;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Returns the oldest policy ID (by CreatedDate) from a set of policy IDs.
     * @param policyIds Set of policy IDs
     * @return Id of the oldest policy
     */
    private static Id getOldestPolicyId(Set<String> policyIds) {
        if (policyIds == null || policyIds.isEmpty()) {
            return null;
        }
        List<VRNA__Policy__c> policies = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds
            ORDER BY CreatedDate ASC
            LIMIT 1
        ];
        return policies.isEmpty() ? null : policies[0].Id;
    }

    /**
     * Fetch email template by developer name
     * @return EmailTemplate record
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
     * Generates grouped quote tables — one table per policy with a policy name header.
     * For single-policy scenarios, produces one table (same as before, no header needed).
     * @param allProposals Flat list of all proposal row maps
     * @param policiesAndProposals Map of policyId -> list of proposalIds for grouping
     * @param docIds Map of proposalId -> list of document IDs
     * @return Combined HTML tables string
     */
    private static String generateGroupedQuoteTables(
        List<Map<String, String>> allProposals,
        Map<String, List<String>> policiesAndProposals,
        Map<String, List<String>> docIds
    ) {
        Boolean isMultiPolicy = policiesAndProposals.size() > 1;

        // Query policy names for table headers (only needed for multi-policy)
        Map<String, String> policyNames = new Map<String, String>();
        if (isMultiPolicy) {
            for (VRNA__Policy__c p : [
                SELECT Id, Name, VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE Id IN :policiesAndProposals.keySet()
                ORDER BY CreatedDate ASC
            ]) {
                String displayName = p.VRNA__Policy_Type__c != null ? p.VRNA__Policy_Type__c : p.Name;
                policyNames.put(p.Id, displayName);
            }
        }

        // Build a lookup: proposalId -> proposal row map
        Map<String, Map<String, String>> proposalById = new Map<String, Map<String, String>>();
        for (Map<String, String> proposal : allProposals) {
            String proposalId = proposal.get('Id');
            if (proposalId != null) {
                proposalById.put(proposalId, proposal);
            }
        }

        String result = '';

        for (String policyId : policiesAndProposals.keySet()) {
            List<String> proposalIdsForPolicy = policiesAndProposals.get(policyId);
            if (proposalIdsForPolicy == null || proposalIdsForPolicy.isEmpty()) {
                continue;
            }

            // Filter proposals for this policy
            List<Map<String, String>> policyProposals = new List<Map<String, String>>();
            for (String proposalId : proposalIdsForPolicy) {
                Map<String, String> proposal = proposalById.get(proposalId);
                if (proposal != null) {
                    policyProposals.add(proposal);
                }
            }

            if (policyProposals.isEmpty()) {
                continue;
            }

            // Add policy name header for multi-policy
            if (isMultiPolicy) {
                String policyName = policyNames.containsKey(policyId) ? policyNames.get(policyId) : 'Policy';
                result +=
                    '<h3 style="margin-top:20px;margin-bottom:10px;color:#24293f;font-size:16px;">' +
                    policyName +
                    '</h3>';
            }

            result += generateQuoteTable(policyProposals, docIds);
        }

        return result;
    }

    /**
     * Generate HTML table for quotes
     * @param proposals containing proposal details
     * @return HTML table string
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
     * Generate table rows for quotes
     * @param proposals List of proposal objects
     * @return HTML table rows string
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

    private static String getDocumentDownloadUrls(List<String> docIds, String carrierShortName) {
        try {
            // Initialize the HTML string
            String htmlString = '<ul style="list-style-type: disc; margin: 0; padding-left: 20px;">';
            for (String docId : docIds) {
                // Integer count = docIds.indexOf(docId) + 1;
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
            // System.debug('Error Creating Synergy file download URL: ' + e.getMessage());
            throw e;
        }
    }

    public static String getDocumentDownloadUrl(String docId) {
        try {
            // Initialize the HTML string
            // String link = '';
            Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
            if (settings != null) {
                String url = settings.Renegade_Base_URL__c + '/synergy/api/v1/public/files/download?encryptedDocId=';
                return url + RI_Utils.encryptString(docId).replace('+', '.').replace('/', '_').replace('=', '-');
            }
            throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
        } catch (Exception e) {
            // System.debug('Error Creating Synergy file download URL: ' + e.getMessage());
            throw e;
        }
    }

    /**
     * Get introductory text from parameters
     * @param additionalParams Map containing parameters
     * @return Introductory text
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
     * Get recommendation text from parameters
     * @param additionalParams Map containing parameters
     * @return Recommendation text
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
     * Fetch coverages based on proposal ID
     * @return Coverage text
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
     * Prepare email message with merged content.
     * For multi-policy, generates one quote table per policy with a policy name header.
     * @param templateResult Rendered email template
     * @param selectedProposals Flat list of all proposal row maps
     * @param additionalParams Map containing intro/recommendation text
     * @param policiesAndProposals Map of policyId -> list of proposalIds for grouping
     * @param docIds Map of proposalId -> list of document IDs
     * @return Prepared EmailMessage
     */
    private static EmailMessage prepareEmailMessage(
        Messaging.SingleEmailMessage templateResult,
        List<Map<String, String>> selectedProposals,
        List<Map<String, String>> additionalParams,
        Map<String, List<String>> policiesAndProposals,
        Map<String, List<String>> docIds
    ) {
        EmailMessage emailMessage = new EmailMessage();

        // Get base template content
        String formattedEmail = templateResult.getHtmlBody();

        // Generate grouped quote tables (one per policy for multi-policy)
        String quoteTable = generateGroupedQuoteTables(selectedProposals, policiesAndProposals, docIds);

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

    public class EmailMessage {
        @AuraEnabled
        public String body { get; set; }
        @AuraEnabled
        public String subject { get; set; }
        @AuraEnabled
        public String plainBody { get; set; }
    }

    private static Boolean isNotNullOrEmpty(String value) {
        return value != null && !String.isEmpty(value) && value != '';
    }
}
