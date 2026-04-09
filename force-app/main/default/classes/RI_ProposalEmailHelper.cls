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
    /** Visualforce template literal; replaced after render (button + fallback anchor). */
    private static final String PROPOSAL_CTA_PLACEHOLDER = 'proposal-cta-href';
    private static final String RECOMMENDATION_HEADER = '<p><b>Recommendation Summary</b></p>';
    private static final String COMMENT_HEADER = '<b>Comment:</b>';
    private static final String DEFAULT_INTRO_TEXT =
        'Thank you for trusting us with your insurance needs. ' +
        'I\'m pleased to share the tailored insurance quote' +
        '  we\'ve prepared for you, offering excellent coverage and value.';

    /** Document icon (#7F5832) for quote download links in email HTML */
    private static final String SVG_DOCUMENT_LINK_ICON =
        '<svg width="16" height="16" viewBox="0 0 16 16" fill="none" xmlns="http://www.w3.org/2000/svg">' +
        '<path d="M12.6441 12.0531V13.6831H3.35742V2.31641H9.67409L12.6441 5.31974V5.73307V10.9097" stroke="#7F5832" stroke-width="0.85" stroke-miterlimit="10"/>' +
        '<path d="M9.67383 2.31641V5.39974H12.6438" stroke="#7F5832" stroke-width="0.85" stroke-miterlimit="10"/>' +
        '<path d="M4.82031 9.44336H11.1803" stroke="#7F5832" stroke-width="0.85" stroke-miterlimit="10"/>' +
        '<path d="M4.82031 10.9062H11.1803" stroke="#7F5832" stroke-width="0.85" stroke-miterlimit="10"/>' +
        '</svg>';
    /** Speech-bubble icon (#7F5832) for proposal notes/comments in email HTML */
    private static final String SVG_NOTES_ICON =
        '<svg width="16" height="16" viewBox="0 0 16 16" fill="none" xmlns="http://www.w3.org/2000/svg">' +
        '<path d="M2.06055 5.48961V3.09961H13.9305V10.9696H12.0005L8.93055 13.9396V10.9696H2.06055V7.48961" stroke="#7F5832" stroke-width="0.85" stroke-miterlimit="10"/>' +
        '<path d="M3.94922 5.49023H10.9492" stroke="#7F5832" stroke-width="0.85" stroke-miterlimit="10"/>' +
        '<path d="M3.94922 7.49023H8.85922" stroke="#7F5832" stroke-width="0.85" stroke-miterlimit="10"/>' +
        '</svg>';

    /**
     * Full-width rounded bar with icon + content (table layout for email clients).
     * @param bottomMargin When false, omits bottom margin (e.g. last block before row end).
     */
    private static String wrapEmailInfoBar(String svgMarkup, String innerHtml, Boolean bottomMargin) {
        String margin = bottomMargin ? 'margin:0 0 8px 0;' : 'margin:0;';
        return '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background-color:#F5F7FC;border-radius:8px;' +
            margin +
            'border-collapse:separate;">' +
            '<tr><td style="padding:12px;">' +
            '<table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr>' +
            '<td style="padding:0 12px 0 0;vertical-align:middle;width:16px;line-height:0;font-size:0;">' +
            svgMarkup +
            '</td>' +
            '<td style="vertical-align:middle;font-size:12px;line-height:16px;color:#232A40;">' +
            innerHtml +
            '</td>' +
            '</tr></table></td></tr></table>';
    }

    private static String wrapEmailInfoBar(String svgMarkup, String innerHtml) {
        return wrapEmailInfoBar(svgMarkup, innerHtml, true);
    }

    /** True when Comments__c is present and not blank (whitespace-only counts as no comment). */
    private static Boolean proposalHasComments(Map<String, String> proposal) {
        return proposal != null && proposal.containsKey('Comments__c') && !String.isBlank(proposal.get('Comments__c'));
    }

    /**
     * Premium cell: $1,234.56/12 mo when Policy_Term__c is set; otherwise $1,234.56 only.
     */
    private static String formatPremiumWithTerm(Map<String, String> proposal) {
        if (proposal == null || !proposal.containsKey('Premium__c') || String.isBlank(proposal.get('Premium__c'))) {
            return '';
        }
        String premRaw = String.valueOf(proposal.get('Premium__c')).trim().replace(',', '');
        while (premRaw.startsWith('$')) {
            premRaw = premRaw.substring(1).trim();
        }
        String termRaw = proposal.containsKey('Policy_Term__c') && !String.isBlank(proposal.get('Policy_Term__c'))
            ? String.valueOf(proposal.get('Policy_Term__c')).trim()
            : '';
        if (termRaw == '-') {
            termRaw = '';
        }

        Decimal amount;
        try {
            amount = Decimal.valueOf(premRaw);
        } catch (Exception e) {
            String suffix = String.isBlank(termRaw) ? '' : '/' + termRaw + ' mo';
            return '$' + premRaw + suffix;
        }

        String dollars = '$' + amount.setScale(2).format();
        if (String.isBlank(termRaw)) {
            return dollars;
        }
        return dollars + '/' + termRaw + ' mo';
    }

    /**
     * Per-policy card: title (Frame spec), full-bleed divider, stacked quote rows (no inner data table).
     */
    private static String generatePolicyQuoteCard(String policyDisplayName, String innerQuoteHtml) {
        return '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="border:1px solid #E6E9F0;border-radius:12px;border-collapse:separate;margin:0 0 20px 0;background-color:#FFFFFF;">' +
            '<tr><td style="padding:16px 20px 0 20px;font-family:NoirNo1,Helvetica,Arial,sans-serif;font-size:14px;font-weight:700;line-height:20px;color:#232A40;">' +
            '<strong style="font-weight:700;">' +
            policyDisplayName +
            '</strong></td></tr>' +
            '<tr><td style="padding:0;height:16px;line-height:16px;font-size:0;">&nbsp;</td></tr>' +
            '<tr><td style="height:1px;padding:0;line-height:0;font-size:0;background-color:#E6E9F0;">&nbsp;</td></tr>' +
            '<tr><td style="padding:16px 20px 20px 20px;">' +
            innerQuoteHtml +
            '</td></tr>' +
            '</table>';
    }

    private static Boolean proposalIsRecommended(Map<String, String> proposal) {
        if (proposal == null || !proposal.containsKey('Competitive_Quote_Flag__c')) {
            return false;
        }
        String v = String.valueOf(proposal.get('Competitive_Quote_Flag__c')).toLowerCase();
        return v == 'true' || v == '1';
    }

    /** 64px circle: carrier logo image or first initial on #F5F7FC (email-safe table cell). */
    private static String buildCarrierAvatarCell(Map<String, String> proposal, String carrierName) {
        String logoUrl = '';
        if (proposal.containsKey('CarrierLogoUrl') && !String.isBlank(proposal.get('CarrierLogoUrl'))) {
            logoUrl = String.valueOf(proposal.get('CarrierLogoUrl')).trim();
        }
        String circleStyle = 'width:64px;height:64px;border-radius:50%;background-color:#F5F7FC;text-align:center;overflow:hidden;';
        String tdStyle = 'width:64px;vertical-align:middle;padding:0 16px 0 0;';
        if (String.isNotBlank(logoUrl)) {
            return '<td style="' +
                tdStyle +
                '"><div style="' +
                circleStyle +
                'line-height:64px;">' +
                '<img src="' +
                logoUrl +
                '" alt="" width="56" height="56" style="display:inline-block;vertical-align:middle;max-width:56px;max-height:56px;object-fit:contain;" />' +
                '</div></td>';
        }
        String initial = '?';
        if (String.isNotBlank(carrierName)) {
            initial = carrierName.substring(0, 1).toUpperCase();
        }
        return '<td style="' +
            tdStyle +
            '"><div style="' +
            circleStyle +
            'line-height:64px;font-family:NoirNo1,Helvetica,Arial,sans-serif;font-size:22px;font-weight:600;color:#232A40;">' +
            initial +
            '</div></td>';
    }

    /** Document link bars only; empty string when there are no files (nothing rendered). */
    private static String buildDocumentsSectionHtml(Map<String, String> proposal, Map<String, List<String>> docIds) {
        if (
            docIds != null &&
            proposal.containsKey('Id') &&
            proposal.get('Id') != null &&
            docIds.containsKey(proposal.get('Id')) &&
            !docIds.get(proposal.get('Id')).isEmpty()
        ) {
            return getDocumentDownloadUrls(
                docIds.get(proposal.get('Id')),
                proposal.containsKey('CarrierShortName') && proposal.get('CarrierShortName') != null
                    ? String.valueOf(proposal.get('CarrierShortName'))
                    : 'Carrier'
            );
        }
        return '';
    }

    /**
     * Separator between quote rows: full-width rule under the content area (flush left with card padding).
     */
    private static String buildQuoteItemSeparator() {
        return '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0">' +
            '<tr><td style="padding:0;height:20px;line-height:20px;font-size:0;">&nbsp;</td></tr>' +
            '<tr><td style="padding:0;border-top:1px solid #E6E9F0;line-height:0;font-size:0;height:1px;">&nbsp;</td></tr>' +
            '<tr><td style="padding:0;height:16px;line-height:16px;font-size:0;">&nbsp;</td></tr>' +
            '</table>';
    }

    /**
     * One carrier block: optional Recommended ribbon, avatar row, optional documents, optional notes.
     * Separators between items are appended after each block in generateQuoteCardInnerHtml (not here).
     */
    private static String buildProposalQuoteBlock(Map<String, String> proposal, Map<String, List<String>> docIds) {
        String html = '';
        String carrierName = proposal.containsKey('CarrierName') && proposal.get('CarrierName') != null
            ? String.valueOf(proposal.get('CarrierName'))
            : '';
        String premiumLine = formatPremiumWithTerm(proposal);
        String coverageHtml = proposal.containsKey('Id') && proposal.get('Id') != null
            ? getCoverageOptionDetails(String.valueOf(proposal.get('Id')))
            : '';

        if (proposalIsRecommended(proposal)) {
            html +=
                '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:0 0 8px 0;"><tr><td style="padding:0;">' +
                '<span style="display:inline-block;background-color:#58C070;color:#FFFFFF;font-family:NoirNo1,Helvetica,Arial,sans-serif;font-size:12px;font-weight:600;line-height:16px;padding:4px 12px 4px 8px;border-radius:0 8px 8px 0;box-shadow:2px 2px 8px rgba(0,0,0,0.25);">Recommended</span>' +
                '</td></tr></table>';
        }

        html +=
            '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0"><tr>' +
            buildCarrierAvatarCell(proposal, carrierName) +
            '<td style="vertical-align:middle;padding:0;">' +
            '<div style="font-family:NoirNo1,Helvetica,Arial,sans-serif;font-size:12px;line-height:16px;color:#5A5F70;">' +
            carrierName +
            '</div>' +
            '<div style="font-family:NoirNo1,Helvetica,Arial,sans-serif;font-size:16px;line-height:24px;font-weight:600;color:#232A40;margin-top:6px;">' +
            premiumLine +
            '</div>';

        if (String.isNotBlank(coverageHtml)) {
            html +=
                '<div style="margin-top:8px;font-family:NoirNo1,Helvetica,Arial,sans-serif;font-size:11px;line-height:16px;color:#5A5F70;">' +
                coverageHtml +
                '</div>';
        }
        html += '</td></tr></table>';

        String docsHtml = buildDocumentsSectionHtml(proposal, docIds);
        if (String.isNotBlank(docsHtml)) {
            html += '<div style="margin:8px 0 0 0;">' + docsHtml + '</div>';
        }

        if (proposalHasComments(proposal)) {
            String notesPad = String.isNotBlank(docsHtml) ? 'padding:4px 0 0 0;' : 'padding:8px 0 0 0;';
            html +=
                '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0"><tr><td style="' +
                notesPad +
                '">' +
                wrapEmailInfoBar(SVG_NOTES_ICON, String.valueOf(proposal.get('Comments__c')).trim(), false) +
                '</td></tr></table>';
        }

        return html;
    }

    private static String generateQuoteCardInnerHtml(
        List<Map<String, String>> proposals,
        Map<String, List<String>> docIds
    ) {
        String html = '';
        Integer n = proposals.size();
        for (Integer i = 0; i < n; i++) {
            html += buildProposalQuoteBlock(proposals[i], docIds);
            if (i < n - 1) {
                html += buildQuoteItemSeparator();
            }
        }
        return html;
    }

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

        VRNA__Policy__c primaryPolicy = getOldestPolicyForProposalEmail(policiesAndProposals.keySet());
        if (primaryPolicy == null) {
            return null;
        }
        Id primaryPolicyId = primaryPolicy.Id;
        String proposalCtaUrl = resolveProposalPortalCtaFromPolicy(primaryPolicy);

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
                    docIds,
                    proposalCtaUrl
                );
            }

            EmailTemplate defaultPlainTemplate = fetchEmailTemplate(DEFAULT_PLAIN_TEXT_TEMPLATE_NAME);

            if (defaultPlainTemplate != null) {
                Messaging.SingleEmailMessage plainTemplateResult = Messaging.renderStoredEmailTemplate(
                    defaultPlainTemplate.Id,
                    contactId,
                    primaryPolicyId
                );
                emailMessage.plainBody = plainTemplateResult.getPlainTextBody();
                if (String.isNotBlank(proposalCtaUrl)) {
                    emailMessage.plainBody += '\n\nView your proposal: ' + proposalCtaUrl;
                }
            }

            return emailMessage;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Oldest policy (by CreatedDate) used for template merge, with account insured link for CTA (same row as merge field relatedTo.VRNA__Account__r.Insured_App_Link__c).
     */
    private static VRNA__Policy__c getOldestPolicyForProposalEmail(Set<String> policyIds) {
        if (policyIds == null || policyIds.isEmpty()) {
            return null;
        }
        List<VRNA__Policy__c> policies = [
            SELECT Id, VRNA__Account__r.Insured_App_Link__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds
            ORDER BY CreatedDate ASC
            LIMIT 1
        ];
        return policies.isEmpty() ? null : policies[0];
    }

    /** Insured portal base from Label.Insured_App_Base_URL (trailing slashes stripped). Fallback when account link is blank. */
    private static String normalizedInsuredAppBaseUrl() {
        String base = Label.Insured_App_Base_URL;
        return String.isNotBlank(base) ? base.replaceAll('/+$', '') : '';
    }

    /**
     * CTA href: VRNA__Account__r.Insured_App_Link__c when set; otherwise normalized Insured_App_Base_URL label.
     */
    private static String resolveProposalPortalCtaFromPolicy(VRNA__Policy__c policy) {
        String labelBase = normalizedInsuredAppBaseUrl();
        if (policy == null) {
            return labelBase;
        }
        if (policy.VRNA__Account__r != null && String.isNotBlank(policy.VRNA__Account__r.Insured_App_Link__c)) {
            return policy.VRNA__Account__r.Insured_App_Link__c;
        }
        return labelBase;
    }

    private static String escapeHrefAttribute(String url) {
        if (String.isBlank(url)) {
            return '';
        }
        return url.replace('&', '&amp;');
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
        Map<String, String> policyNames = new Map<String, String>();
        for (VRNA__Policy__c p : [
            SELECT Id, Name, VRNA__Policy_Type__c
            FROM VRNA__Policy__c
            WHERE Id IN :policiesAndProposals.keySet()
            ORDER BY CreatedDate ASC
        ]) {
            String displayName = p.VRNA__Policy_Type__c != null ? p.VRNA__Policy_Type__c : p.Name;
            policyNames.put(p.Id, displayName);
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

            String policyName = policyNames.containsKey(policyId) ? policyNames.get(policyId) : 'Policy';
            result += generatePolicyQuoteCard(policyName, generateQuoteCardInnerHtml(policyProposals, docIds));
        }

        return result;
    }

    private static String getDocumentDownloadUrls(List<String> docIds, String carrierShortName) {
        try {
            String htmlString = '';
            Integer total = docIds.size();
            for (Integer i = 0; i < total; i++) {
                String docId = docIds[i];
                Boolean addBottomMargin = i < total - 1;
                String linkLabel = carrierShortName + ' - Quote';
                String linkHtml =
                    '<a href="' +
                    getDocumentDownloadUrl(docId) +
                    '" target="_blank" style="font-family:NoirNo1,Helvetica,Arial,sans-serif;font-size:12px;line-height:16px;color:#232A40;text-decoration:underline;">' +
                    linkLabel +
                    '</a>';
                htmlString += wrapEmailInfoBar(SVG_DOCUMENT_LINK_ICON, linkHtml, addBottomMargin);
            }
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
        String htmlString = '<ul style="list-style-type:disc;margin:0;padding-left:18px;font-size:11px;line-height:16px;color:#5A5F70;">';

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
     * @param proposalCtaUrl Insured portal href (stored link, computed from label, or label base)
     * @return Prepared EmailMessage
     */
    private static EmailMessage prepareEmailMessage(
        Messaging.SingleEmailMessage templateResult,
        List<Map<String, String>> selectedProposals,
        List<Map<String, String>> additionalParams,
        Map<String, List<String>> policiesAndProposals,
        Map<String, List<String>> docIds,
        String proposalCtaUrl
    ) {
        EmailMessage emailMessage = new EmailMessage();

        // Get base template content
        String formattedEmail = templateResult.getHtmlBody();

        // Generate grouped quote tables (one per policy for multi-policy)
        String quoteTable = generateGroupedQuoteTables(selectedProposals, policiesAndProposals, docIds);

        // Get introductory and recommendation text
        String introText = getIntroText(additionalParams);
        String recommendationText = getRecommendationText(additionalParams);

        String hrefForAttribute = escapeHrefAttribute(
            String.isNotBlank(proposalCtaUrl) ? proposalCtaUrl : normalizedInsuredAppBaseUrl()
        );

        String recommendationBlock = String.isNotBlank(recommendationText)
            ? '<div style="padding:16px 0 24px 0;">' + recommendationText + '</div>'
            : '';

        // Replace placeholders
        formattedEmail = formattedEmail
            .replace(QUOTES_PLACEHOLDER, quoteTable)
            .replace(INTRO_PLACEHOLDER, introText)
            .replace(RECOMMENDATION_PLACEHOLDER, recommendationBlock)
            .replace(PROPOSAL_CTA_PLACEHOLDER, hrefForAttribute);

        // Set email message properties
        emailMessage.body = formattedEmail;
        emailMessage.subject = buildEmailSubject(policiesAndProposals);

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

    private static String buildEmailSubject(Map<String, List<String>> policiesAndProposals) {
        if (policiesAndProposals.size() == 1) {
            String policyId = new List<String>(policiesAndProposals.keySet())[0];
            List<VRNA__Policy__c> policies = [
                SELECT VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];
            if (!policies.isEmpty() && String.isNotBlank(policies[0].VRNA__Policy_Type__c)) {
                return 'Your ' + policies[0].VRNA__Policy_Type__c + ' Quotes Are Ready for You - Check Now';
            }
        }
        return 'Your Quotes Are Ready - Check Them Now';
    }

    private static Boolean isNotNullOrEmpty(String value) {
        return value != null && !String.isEmpty(value) && value != '';
    }
}
