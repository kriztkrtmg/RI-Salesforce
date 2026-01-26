/**
 * @description       : Helper class for generating email preview for proposal
 * @author            : Binod
 * @last modified on  : 01-26-2026
 **/
@SuppressWarnings(
    'PMD.ApexSharingViolations, PMD.ApexXSSFromURLParam, PMD.IfStmtsMustUseBraces, PMD.IfElseStmtsMustUseBraces, PMD.ExcessiveParameterList, PMD.VfUnescapeEl, PMD.CognitiveComplexity'
)
public class RI_ProposalVisualForcePageHelper {
    public Contact contact { get; set; }
    public VRNA__Policy__c policy { get; set; }
    public List<Proposed_Carrier__c> proposals { get; set; }
    public Account user { get; set; }
    public Map<String, Map<String, String>> coverageCarrierPremiumMap { get; set; }
    public Map<String, String> carrierNameVSdocIdsMap { get; set; }
    public List<String> selectedPageSections { get; set; }
    public String agencyPhoneNumberFormatted { get; set; }

    public static final Map<String, PageReference> PROPOSAL_PAGES = new Map<String, PageReference>();
    static {
        PROPOSAL_PAGES.put('heading', Page.Proposal_Page_Heading);
        PROPOSAL_PAGES.put('commitment', Page.Proposal_Page_Commitment);
        PROPOSAL_PAGES.put('quoteSummary', Page.Proposal_Page_Quote_Summary);
        PROPOSAL_PAGES.put('riskOverview', Page.Proposal_Page_Risk_Overview);
        PROPOSAL_PAGES.put('appointedCarriers', Page.Proposal_Page_Appointed_Carriers);
        PROPOSAL_PAGES.put('crossSell', Page.Proposal_Page_Cross_Sell);
        PROPOSAL_PAGES.put('thankYou', Page.Proposal_Page_Thank_You);
    }

    public RI_ProposalVisualForcePageHelper() {
        initializeParameters();
    }

    private void initializeParameters() {
        try {
            String contactId = ApexPages.currentPage().getParameters().get('contactId');
            String policyId = ApexPages.currentPage().getParameters().get('policyId');
            String proposalIds = ApexPages.currentPage().getParameters().get('proposalIds');

            contact = fetchContact(contactId);
            policy = fetchPolicy(policyId);
            proposals = fetchProposals(proposalIds);
            user = fetchUserFromPolicy(policy);
            agencyPhoneNumberFormatted = getFormattedAgencyPhone(policy.Agency_Phones__c);

            fetchDocumentIds(proposalIds);

            List<Proposed_Coverage__c> coverages = fetchCoverages(proposalIds);

            populateCoverageCarrierData(coverages, proposals);
        } catch (Exception e) {
            Logger.error('exception occurred during Visual force page initialization' + e);
            Logger.saveLog();
        }
    }

    private Contact fetchContact(String contactId) {
        return contactId != null ? [SELECT Id, Name, Phone FROM Contact WHERE Id = :contactId LIMIT 1] : null;
    }

    private VRNA__Policy__c fetchPolicy(String policyId) {
        return policyId != null
            ? [
                  SELECT
                      Id,
                      Name,
                      VRNA__Primary_Producer__c,
                      VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c,
                      VRNA__Account_Manager__c,
                      VRNA__Account_Manager__r.SF_18_Digit_User_ID__c,
                      VRNA__Policy_Type__c,
                      VRNA__Department__c,
                      Agency_Phones__c
                  FROM VRNA__Policy__c
                  WHERE Id = :policyId
                  LIMIT 1
              ]
            : null;
    }

    private Account fetchUserFromPolicy(VRNA__Policy__c policy) {
        if (policy == null)
            return null;
        String sfUserId = policy.VRNA__Primary_Producer__c != null &&
            policy.VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c != null
            ? policy.VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c
            : policy.VRNA__Account_Manager__r.SF_18_Digit_User_ID__c;
        return sfUserId != null
            ? [
                  SELECT
                      Id,
                      Name,
                      VRNA__First_Name__c,
                      VRNA__Last_Name__c,
                      VRNA__Email__c,
                      Phone,
                      VRNA__Cell_Phone__c,
                      LinkedIn_Profile_URL__c,
                      Experience__c,
                      Approach__c,
                      Certifications__c,
                      Community_Involvement__c,
                      Expertise__c,
                      Agent_Bio__c
                  FROM Account
                  WHERE VRNA__Producers_User_Record__c = :sfUserId
                  LIMIT 1
              ]
            : null;
    }

    private List<Proposed_Carrier__c> fetchProposals(String proposalIds) {
        if (String.isEmpty(proposalIds))
            return new List<Proposed_Carrier__c>();
        List<String> proposalListIds = proposalIds.split(',');
        return [
            SELECT Id, Name, Carrier_Name__r.Name, Premium__c, Policy_Term__c
            FROM Proposed_Carrier__c
            WHERE Id IN :proposalListIds
            ORDER BY Carrier_Name__r.Name
        ];
    }

    private void fetchDocumentIds(String proposalIds) {
        carrierNameVSdocIdsMap = new Map<String, String>();
        if (!String.isEmpty(proposalIds)) {
            List<String> proposalListIds = proposalIds.split(',');

            for (String quoteId : proposalListIds) {
                List<RI_VDocFileResponse> documentsResponses = RI_DocumentUploadController.getUploadedDocuments(
                    quoteId,
                    null,
                    null
                );
                if (documentsResponses != null && !documentsResponses.isEmpty()) {
                    carrierNameVSdocIdsMap.put(
                        quoteId,
                        RI_ProposalEmailHelper.getDocumentDownloadUrl(
                            '{"docId":"' +
                                documentsResponses[0].docId +
                                '","fileName":"' +
                                documentsResponses[0].fileName +
                                '"}'
                        )
                    );
                } else {
                    carrierNameVSdocIdsMap.put(quoteId, '-');
                }
            }
        }
    }

    private List<Proposed_Coverage__c> fetchCoverages(String proposalIds) {
        if (String.isEmpty(proposalIds))
            return new List<Proposed_Coverage__c>();
        List<String> proposalListIds = proposalIds.split(',');
        return [
            SELECT
                Id,
                Name,
                Proposed_Carrier__r.Carrier_Name__r.Name,
                Coverage_Value__c,
                Coverage_Type__c,
                Value_Type__c
            FROM Proposed_Coverage__c
            WHERE Proposed_Carrier__c IN :proposalListIds
        ];
    }

    private void populateCoverageCarrierData(
        List<Proposed_Coverage__c> coverages,
        List<Proposed_Carrier__c> proposals
    ) {
        coverageCarrierPremiumMap = new Map<String, Map<String, String>>();

        for (Proposed_Coverage__c coverage : coverages) {
            String proposalId = coverage.Proposed_Carrier__c;
            String coverageName = coverage.Coverage_Type__c;
            String coverageValue = formatCoverageValue(coverage.Coverage_Value__c, coverage.Value_Type__c);

            if (proposalId == null || coverageName == null)
                continue;

            // Populate carrier document links
            String carrierId = coverage.Proposed_Carrier__c;

            // Populate coverage map
            if (!coverageCarrierPremiumMap.containsKey(coverageName)) {
                coverageCarrierPremiumMap.put(coverageName, new Map<String, String>());
            }
            coverageCarrierPremiumMap.get(coverageName).put(proposalId, coverageValue);
        }

        normalizeCarrierPremiumData(proposals);
    }

    private String formatCoverageValue(String value, String valueType) {
        if (String.isEmpty(valueType))
            return value;
        return valueType.equalsIgnoreCase('Currency')
            ? convertToDouble(value)
            : (valueType.equalsIgnoreCase('Percentage') ? value + '%' : value);
    }

    private String convertToDouble(String value) {
        try {
            Decimal numericValue = Decimal.valueOf(value); // Convert String to Decimal
            // Format the numeric value to two decimal places
            String formattedValue = numericValue.setScale(2).format();
            return '$' + formattedValue; // Return the value prefixed with '$'
        } catch (Exception e) {
            return '$' + value; // if conversion fails, return the original value with '$'
        }
    }

    private void normalizeCarrierPremiumData(List<Proposed_Carrier__c> proposals) {
        for (String coverageName : coverageCarrierPremiumMap.keySet()) {
            Map<String, String> carrierPremiumMap = coverageCarrierPremiumMap.get(coverageName);
            for (Proposed_Carrier__c proposal : proposals) {
                if (!carrierPremiumMap.containsKey(proposal.Id)) {
                    carrierPremiumMap.put(proposal.Id, '-');
                }
            }
        }
    }

    @AuraEnabled
    public static Map<String, String> generateHtmlContentForProposalPages(
        List<Map<String, String>> selectedProposals,
        String policyId,
        Id contactId
    ) {
        if (selectedProposals == null || selectedProposals.isEmpty() || policyId == null || contactId == null) {
            return null;
        }

        Map<String, String> htmlContentMap = new Map<String, String>();

        List<String> proposalIds = extractProposalIds(selectedProposals);

        if (Test.isRunningTest()) {
            htmlContentMap.put('pageName', '<html><body>Mock Preview Content</body></html>');
            return htmlContentMap;
        }

        Map<String, Boolean> visibleProposalPages = generateVisiblePagesMap(policyId);

        try {
            for (String pageName : PROPOSAL_PAGES.keySet()) {
                Boolean shouldInclude =
                    !visibleProposalPages.containsKey(pageName) || visibleProposalPages.get(pageName);
                if (shouldInclude) {
                    PageReference vfPage = PROPOSAL_PAGES.get(pageName);
                    vfPage.getParameters().put('contactId', contactId);
                    vfPage.getParameters().put('policyId', policyId);
                    vfPage.getParameters().put('proposalIds', String.join(proposalIds, ','));
                    Blob htmlBlob = vfPage.getContent();
                    htmlContentMap.put(pageName, htmlBlob.toString());
                }
            }
        } catch (Exception e) {
            Logger.error('proposal preview HtmlContent error' + e);
            Logger.saveLog();
            throw new AuraHandledException(e.getMessage());
        }
        return htmlContentMap;
    }

    private static Map<String, Boolean> generateVisiblePagesMap(String policyId) {
        Map<String, Boolean> visibleProposalPages = new Map<String, Boolean>();

        // Early return if no policy ID provided
        if (String.isBlank(policyId)) {
            return visibleProposalPages;
        }

        List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(Id.valueOf(policyId));
        if (policies.isEmpty()) {
            return visibleProposalPages;
        }

        VRNA__Policy__c policy = policies[0];
        String policyType = policy.VRNA__Policy_Type__c;
        String department = policy.VRNA__Department__c;

        // Define sets for cleaner policy type checking
        Set<String> riskOverviewEligiblePolicyTypes = new Set<String>{
            'Personal Auto',
            'Homeowners',
            'Personal Umbrella'
        };

        Set<String> crossSellEligibleTypes = new Set<String>{ 'Personal Auto', 'Homeowners' };

        // Determine page visibility
        Boolean showRiskOverview = riskOverviewEligiblePolicyTypes.contains(policyType) || department == 'Commercial';

        Boolean showCrossSell = crossSellEligibleTypes.contains(policyType) && department == 'Personal';

        visibleProposalPages.put('riskOverview', showRiskOverview);
        visibleProposalPages.put('crossSell', showCrossSell);

        return visibleProposalPages;
    }

    /**
     * @description Formats the agency phone number to a standard format
     * @param rawPhoneNumber The raw phone number string
     * @return String The formatted phone number
     */
    public static String getFormattedAgencyPhone(String rawPhoneNumber) {
        String raw = rawPhoneNumber.replaceAll('\\D', ''); // Remove non-digits

        if (raw.length() == 10) {
            return '+1 (' + raw.substring(0, 3) + ') ' + raw.substring(3, 6) + '-' + raw.substring(6);
        } else if (raw.length() == 11 && raw.startsWith('1')) {
            return '+1 (' + raw.substring(1, 4) + ') ' + raw.substring(4, 7) + '-' + raw.substring(7);
        } else {
            return '+1' + raw; // fallback to original
        }
    }

    @AuraEnabled
    public static String generatePagePreview(
        List<Map<String, String>> selectedProposals,
        List<Map<String, String>> additionalParams,
        String policyId,
        Id contactId,
        Map<String, List<String>> docIds,
        List<String> selectedPageSections
    ) {
        return mergeTemplate(selectedProposals, additionalParams, policyId, contactId, selectedPageSections);
    }

    private static String mergeTemplate(
        List<Map<String, String>> selectedProposals,
        List<Map<String, String>> additionalParams,
        Id policyId,
        Id contactId,
        List<String> selectedPageSections
    ) {
        if (isInvalidInput(selectedProposals, additionalParams, policyId, contactId))
            return null;

        try {
            List<String> proposalIds = extractProposalIds(selectedProposals);
            String proposalHtmlContent = fetchVisualForceTemplate(
                contactId,
                policyId,
                String.join(proposalIds, ','),
                selectedPageSections
            );
            return proposalHtmlContent != null ? proposalHtmlContent : null;
        } catch (Exception e) {
            Logger.error('Error fetching Visualforce template: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException(e.getMessage());
        }
    }

    private static Boolean isInvalidInput(
        List<Map<String, String>> selectedProposals,
        List<Map<String, String>> additionalParams,
        Id policyId,
        Id contactId
    ) {
        return selectedProposals == null || selectedProposals.isEmpty() || policyId == null || contactId == null;
    }

    private static List<String> extractProposalIds(List<Map<String, String>> selectedProposals) {
        List<String> proposalIds = new List<String>();
        for (Map<String, String> proposal : selectedProposals) {
            String id = proposal.get('Id');
            if (!String.isEmpty(id)) {
                proposalIds.add(id);
            }
        }
        return proposalIds;
    }

    private static String fetchVisualForceTemplate(
        String contactId,
        String policyId,
        String proposalIds,
        List<String> selectedPageSections
    ) {
        if (Test.isRunningTest()) {
            return '<html><body>Mock Preview Content</body></html>';
        }
        try {
            PageReference vfPage = Page.Proposal_Page;
            vfPage.getParameters().put('contactId', contactId);
            vfPage.getParameters().put('policyId', policyId);
            vfPage.getParameters().put('proposalIds', proposalIds);
            vfPage.getParameters().put('selectedPageSections', String.join(selectedPageSections, ','));

            Blob htmlBlob = vfPage.getContent();
            return htmlBlob.toString();
        } catch (Exception e) {
            Logger.error('Error fetching Visualforce template: ' + e.getMessage());
            Logger.saveLog();
        }
        return null;
    }
}
