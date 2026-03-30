/**
 * @description       : Helper class for generating email preview for proposal
 * @author            : Binod Mishra
 * @last modified on  : 01-26-2026
 **/
@SuppressWarnings(
    'PMD.ApexSharingViolations, PMD.NcssMethodCount, PMD.ApexDoc, PMD.OperationWithLimitsInLoop, PMD.ApexXSSFromURLParam, PMD.IfStmtsMustUseBraces, PMD.IfElseStmtsMustUseBraces, PMD.ExcessiveParameterList, PMD.VfUnescapeEl, PMD.CognitiveComplexity, PMD.StdCyclomaticComplexity, PMD.CyclomaticComplexity, PMD.ApexCRUDViolation, PMD.UnusedLocalVariable'
)
/**
 * @description Helper class for generating Visualforce page for proposal
 * @author Binod Mishra
 * @last modified on 01-26-2026
 */
public class RI_ProposalVisualForcePageHelper {
    /**
     * @description The proposal pages
     */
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

    /**
     * @description The contact
     */
    public Contact contact { get; set; }
    /**
     * @description The primary policy (first/oldest — used for heading, agent info, etc.)
     */
    public VRNA__Policy__c policy { get; set; }
    /**
     * @description All proposals across all policies (kept for backward compat)
     */
    public List<Proposed_Carrier__c> proposals { get; set; }
    /**
     * @description The user
     */
    public Account user { get; set; }
    /**
     * @description The coverage carrier premium map (for all proposals — backward compat)
     */
    public Map<String, Map<String, String>> coverageCarrierPremiumMap { get; set; }
    /**
     * @description The carrier name vs document IDs map
     */
    public Map<String, String> carrierNameVSdocIdsMap { get; set; }
    /**
     * @description The selected page sections
     */
    public List<String> selectedPageSections { get; set; }
    /**
     * @description The agency phone number formatted
     */
    public String agencyPhoneNumberFormatted { get; set; }

    /**
     * @description Per-policy quote summary data for multi-policy PDF rendering.
     *              Each entry contains a policy's name, proposals, coverage map, and doc links.
     *              For single-policy, this list has one entry.
     */
    public List<PolicyQuoteSummary> policyQuoteSummaries { get; set; }

    /**
     * @description One policy per unique eligible type for multi-type risk overview rendering.
     *              Eligible types: Personal Auto, Homeowners, Personal Umbrella, Commercial (dept).
     */
    public List<VRNA__Policy__c> riskOverviewPolicies { get; set; }

    /**
     * @description Wrapper class for per-policy quote summary data used in VF page rendering
     */
    public class PolicyQuoteSummary {
        public String policyId { get; set; }
        public String policyName { get; set; }
        public List<Proposed_Carrier__c> proposals { get; set; }
        public Map<String, Map<String, String>> coverageCarrierPremiumMap { get; set; }
        public Map<String, String> carrierNameVSdocIdsMap { get; set; }
    }

    /**
     * @description Constructor for RI_ProposalVisualForcePageHelper
     */
    public RI_ProposalVisualForcePageHelper() {
        initializeParameters();
    }

    /**
     * @description Initializes the parameters for the Visualforce page.
     *              Supports multi-policy via 'policyIds' URL param (comma-separated).
     *              Falls back to single 'policyId' param for backward compatibility.
     */
    private void initializeParameters() {
        try {
            String contactId = ApexPages.currentPage().getParameters().get('contactId');
            String policyIdsParam = ApexPages.currentPage().getParameters().get('policyIds');
            String policyId = ApexPages.currentPage().getParameters().get('policyId');
            String proposalIds = ApexPages.currentPage().getParameters().get('proposalIds');

            // Determine the list of policy IDs
            List<String> policyIdsList = new List<String>();
            if (!String.isEmpty(policyIdsParam)) {
                policyIdsList = policyIdsParam.split(',');
            } else if (!String.isEmpty(policyId)) {
                policyIdsList.add(policyId);
            }

            contact = fetchContact(contactId);

            // Primary policy — first in list (used for heading, agent info, etc.)
            String primaryPolicyId = policyIdsList.isEmpty() ? null : policyIdsList[0];
            policy = fetchPolicy(primaryPolicyId);
            user = fetchUserFromPolicy(policy);
            agencyPhoneNumberFormatted = policy != null &&
                policy.Agency_Phones__c != null
                ? getFormattedAgencyPhone(policy.Agency_Phones__c)
                : '';

            // All proposals across all policies (backward compat)
            proposals = fetchProposals(proposalIds);
            fetchDocumentIds(proposalIds);
            List<Proposed_Coverage__c> allCoverages = fetchCoverages(proposalIds);
            populateCoverageCarrierData(allCoverages, proposals);

            // Build per-policy quote summary data
            policyQuoteSummaries = buildPolicyQuoteSummaries(policyIdsList, proposalIds);

            // Build unique-type list for risk overview
            riskOverviewPolicies = buildRiskOverviewPolicies(policyIdsList);
        } catch (Exception e) {
            Logger.error('exception occurred during Visual force page initialization' + e);
            Logger.saveLog();
        }
    }

    /**
     * @description Builds a list of PolicyQuoteSummary — one per policy.
     *              Each contains only that policy's proposals, coverage map, and doc links.
     * @param policyIdsList Ordered list of policy IDs
     * @param allProposalIds Comma-separated string of all proposal IDs
     * @return List<PolicyQuoteSummary> Per-policy data
     */
    private List<PolicyQuoteSummary> buildPolicyQuoteSummaries(List<String> policyIdsList, String allProposalIds) {
        List<PolicyQuoteSummary> summaries = new List<PolicyQuoteSummary>();
        if (policyIdsList == null || policyIdsList.isEmpty() || String.isEmpty(allProposalIds)) {
            return summaries;
        }

        // Query all proposals with their Policy__c to group them
        List<String> allProposalIdsList = allProposalIds.split(',');
        List<Proposed_Carrier__c> allProposals = [
            SELECT Id, Name, Carrier_Name__r.Name, Premium__c, Policy_Term__c, Policy__c
            FROM Proposed_Carrier__c
            WHERE Id IN :allProposalIdsList
            ORDER BY Carrier_Name__r.Name
        ];

        // Group proposals by policy
        Map<String, List<Proposed_Carrier__c>> proposalsByPolicy = new Map<String, List<Proposed_Carrier__c>>();
        for (Proposed_Carrier__c p : allProposals) {
            String polId = p.Policy__c;
            if (!proposalsByPolicy.containsKey(polId)) {
                proposalsByPolicy.put(polId, new List<Proposed_Carrier__c>());
            }
            proposalsByPolicy.get(polId).add(p);
        }

        // Query policy names
        Map<String, VRNA__Policy__c> policyMap = new Map<String, VRNA__Policy__c>(
            [
                SELECT Id, Name, VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE Id IN :policyIdsList
            ]
        );

        // Build summaries in order
        for (String polId : policyIdsList) {
            List<Proposed_Carrier__c> policyProposals = proposalsByPolicy.containsKey(polId)
                ? proposalsByPolicy.get(polId)
                : new List<Proposed_Carrier__c>();

            if (policyProposals.isEmpty()) {
                continue;
            }

            PolicyQuoteSummary summary = new PolicyQuoteSummary();
            summary.policyId = polId;

            VRNA__Policy__c pol = policyMap.get(polId);
            summary.policyName = pol != null &&
                pol.VRNA__Policy_Type__c != null
                ? pol.VRNA__Policy_Type__c
                : (pol != null ? pol.Name : 'Policy');

            summary.proposals = policyProposals;

            // Build per-policy coverage map
            List<String> policyProposalIds = new List<String>();
            for (Proposed_Carrier__c pp : policyProposals) {
                policyProposalIds.add(pp.Id);
            }

            List<Proposed_Coverage__c> policyCoverages = fetchCoverages(String.join(policyProposalIds, ','));
            summary.coverageCarrierPremiumMap = new Map<String, Map<String, String>>();
            for (Proposed_Coverage__c cov : policyCoverages) {
                String coverageName = cov.Coverage_Type__c;
                String coverageValue = formatCoverageValue(cov.Coverage_Value__c, cov.Value_Type__c);
                if (cov.Proposed_Carrier__c == null || coverageName == null)
                    continue;

                if (!summary.coverageCarrierPremiumMap.containsKey(coverageName)) {
                    summary.coverageCarrierPremiumMap.put(coverageName, new Map<String, String>());
                }
                summary.coverageCarrierPremiumMap.get(coverageName).put(cov.Proposed_Carrier__c, coverageValue);
            }
            // Normalize: fill missing carriers with '-'
            for (String covName : summary.coverageCarrierPremiumMap.keySet()) {
                Map<String, String> covMap = summary.coverageCarrierPremiumMap.get(covName);
                for (Proposed_Carrier__c pp : policyProposals) {
                    if (!covMap.containsKey(pp.Id)) {
                        covMap.put(pp.Id, '-');
                    }
                }
            }

            // Per-policy doc IDs
            summary.carrierNameVSdocIdsMap = new Map<String, String>();
            for (String proposalId : policyProposalIds) {
                if (carrierNameVSdocIdsMap != null && carrierNameVSdocIdsMap.containsKey(proposalId)) {
                    summary.carrierNameVSdocIdsMap.put(proposalId, carrierNameVSdocIdsMap.get(proposalId));
                } else {
                    summary.carrierNameVSdocIdsMap.put(proposalId, '-');
                }
            }

            summaries.add(summary);
        }

        return summaries;
    }

    /**
     * @description Builds a de-duplicated list of policies for risk overview — one per unique
     *              eligible type (Personal Auto, Homeowners, Personal Umbrella, Commercial).
     * @param policyIdsList Ordered list of policy IDs
     * @return List<VRNA__Policy__c> One representative policy per unique eligible type
     */
    private List<VRNA__Policy__c> buildRiskOverviewPolicies(List<String> policyIdsList) {
        List<VRNA__Policy__c> result = new List<VRNA__Policy__c>();
        if (policyIdsList == null || policyIdsList.isEmpty()) {
            return result;
        }

        Set<String> eligibleTypes = new Set<String>{ 'Personal Auto', 'Homeowners', 'Personal Umbrella' };

        List<VRNA__Policy__c> allPolicies = [
            SELECT Id, VRNA__Policy_Type__c, VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIdsList
        ];

        Set<String> seenTypes = new Set<String>();
        for (VRNA__Policy__c p : allPolicies) {
            String pType = p.VRNA__Policy_Type__c;
            if (pType != null && eligibleTypes.contains(pType) && !seenTypes.contains(pType)) {
                seenTypes.add(pType);
                result.add(p);
            }
            if (p.VRNA__Department__c == 'Commercial' && !seenTypes.contains('Commercial')) {
                seenTypes.add('Commercial');
                result.add(p);
            }
        }
        return result;
    }

    /**
     * @description Fetches the contact from the database
     * @param contactId The ID of the contact
     * @return Contact The contact
     */
    private Contact fetchContact(String contactId) {
        if (contactId == null)
            return null;
        List<Contact> contacts = [SELECT Id, Name, Phone FROM Contact WHERE Id = :contactId LIMIT 1];
        return contacts.isEmpty() ? null : contacts[0];
    }

    /**
     * @description Fetches the policy from the database
     * @param policyId The ID of the policy
     * @return VRNA__Policy__c The policy
     */
    private VRNA__Policy__c fetchPolicy(String policyId) {
        if (policyId == null)
            return null;
        List<VRNA__Policy__c> policies = [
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
        ];
        return policies.isEmpty() ? null : policies[0];
    }

    /**
     * @description Fetches the user from the database
     * @param policy The policy
     * @return Account The user
     */
    private Account fetchUserFromPolicy(VRNA__Policy__c policy) {
        if (policy == null)
            return null;
        String sfUserId = policy.VRNA__Primary_Producer__c != null &&
            policy.VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c != null
            ? policy.VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c
            : policy.VRNA__Account_Manager__r.SF_18_Digit_User_ID__c;
        if (sfUserId == null)
            return null;
        List<Account> accounts = [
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
        ];
        return accounts.isEmpty() ? null : accounts[0];
    }

    /**
     * @description Fetches the proposals from the database
     * @param proposalIds The IDs of the proposals
     * @return List<Proposed_Carrier__c> The proposals
     */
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

    /**
     * @description Fetches the document IDs from the database
     * @param proposalIds The IDs of the proposals
     */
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

    /**
     * @description Fetches the coverages from the database
     * @param proposalIds The IDs of the proposals
     * @return List<Proposed_Coverage__c> The coverages
     */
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

    /**
     * @description Populates the coverage carrier data
     * @param coverages The coverages
     * @param proposals The proposals
     */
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

    /**
     * @description Formats the coverage value
     * @param value The value
     * @param valueType The value type
     * @return String The formatted value
     */
    private String formatCoverageValue(String value, String valueType) {
        if (String.isEmpty(valueType))
            return value;
        return valueType.equalsIgnoreCase('Currency')
            ? convertToDouble(value)
            : (valueType.equalsIgnoreCase('Percentage') ? value + '%' : value);
    }

    /**
     * @description Converts the value to a double
     * @param value The value
     * @return String The converted value
     */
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

    /**
     * @description Normalizes the carrier premium data
     * @param proposals The proposals
     */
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

    /**
     * @description Generates the HTML content for the proposal pages.
     *              Accepts a map of policyId -> list of proposalIds to support
     *              both single-policy and multi-policy flows.
     *              For quoteSummary, generates one slide per policy.
     *              For all other pages (heading, commitment, riskOverview, etc.),
     *              generates a single slide using the first policy's context.
     * @param policiesAndProposals Map of policyId -> List of proposalIds
     * @param contactId The ID of the contact
     * @return Map<String, String> The HTML content keyed by page name
     *         (quoteSummary pages keyed as quoteSummary_<policyId> for multi-policy)
     */
    @AuraEnabled
    public static Map<String, String> generateHtmlContentForProposalPages(
        Map<String, List<String>> policiesAndProposals,
        Id contactId
    ) {
        if (policiesAndProposals == null || policiesAndProposals.isEmpty() || contactId == null) {
            return null;
        }

        Map<String, String> htmlContentMap = new Map<String, String>();
        List<String> policyIds = new List<String>(policiesAndProposals.keySet());
        String primaryPolicyId = policyIds[0];
        Boolean isMultiPolicy = policyIds.size() > 1;

        if (Test.isRunningTest()) {
            htmlContentMap.put('pageName', '<html><body>Mock Preview Content</body></html>');
            return htmlContentMap;
        }

        Map<String, Boolean> visibleProposalPages = generateVisiblePagesMap(policyIds);

        // Collect all proposal IDs across all policies (for non-quoteSummary pages)
        List<String> allProposalIds = new List<String>();
        for (List<String> ids : policiesAndProposals.values()) {
            allProposalIds.addAll(ids);
        }

        try {
            for (String pageName : PROPOSAL_PAGES.keySet()) {
                Boolean shouldInclude =
                    !visibleProposalPages.containsKey(pageName) || visibleProposalPages.get(pageName);
                if (!shouldInclude) {
                    continue;
                }

                if (pageName == 'quoteSummary') {
                    // Generate one quoteSummary slide per policy
                    for (String policyId : policyIds) {
                        List<String> proposalIdsForPolicy = policiesAndProposals.get(policyId);
                        if (proposalIdsForPolicy == null || proposalIdsForPolicy.isEmpty()) {
                            continue;
                        }
                        PageReference vfPage = PROPOSAL_PAGES.get(pageName);
                        vfPage.getParameters().put('contactId', contactId);
                        vfPage.getParameters().put('policyId', policyId);
                        vfPage.getParameters().put('proposalIds', String.join(proposalIdsForPolicy, ','));
                        Blob htmlBlob = vfPage.getContent();
                        // For single policy, keep original key for backward compatibility
                        String mapKey = isMultiPolicy ? 'quoteSummary_' + policyId : 'quoteSummary';
                        htmlContentMap.put(mapKey, htmlBlob.toString());
                    }
                } else if (pageName == 'riskOverview') {
                    // Generate one riskOverview slide per unique eligible policy type
                    Set<String> eligibleTypes = new Set<String>{ 'Personal Auto', 'Homeowners', 'Personal Umbrella' };
                    Map<String, String> typeToRepPolicyId = new Map<String, String>();
                    List<VRNA__Policy__c> roPolicies = [
                        SELECT Id, VRNA__Policy_Type__c, VRNA__Department__c
                        FROM VRNA__Policy__c
                        WHERE Id IN :policyIds
                    ];
                    for (VRNA__Policy__c p : roPolicies) {
                        String pType = p.VRNA__Policy_Type__c;
                        if (pType != null && eligibleTypes.contains(pType) && !typeToRepPolicyId.containsKey(pType)) {
                            typeToRepPolicyId.put(pType, p.Id);
                        }
                        if (p.VRNA__Department__c == 'Commercial' && !typeToRepPolicyId.containsKey('Commercial')) {
                            typeToRepPolicyId.put('Commercial', p.Id);
                        }
                    }
                    Boolean isMultiType = typeToRepPolicyId.size() > 1;
                    for (String typeName : typeToRepPolicyId.keySet()) {
                        String repPolicyId = typeToRepPolicyId.get(typeName);
                        PageReference vfPage = PROPOSAL_PAGES.get(pageName);
                        vfPage.getParameters().put('contactId', contactId);
                        vfPage.getParameters().put('policyId', repPolicyId);
                        vfPage.getParameters().put('proposalIds', String.join(allProposalIds, ','));
                        Blob htmlBlob = vfPage.getContent();
                        String mapKey = isMultiType ? 'riskOverview_' + repPolicyId : 'riskOverview';
                        htmlContentMap.put(mapKey, htmlBlob.toString());
                    }
                } else {
                    // All other pages: generate once using the primary policy context
                    PageReference vfPage = PROPOSAL_PAGES.get(pageName);
                    vfPage.getParameters().put('contactId', contactId);
                    vfPage.getParameters().put('policyId', primaryPolicyId);
                    vfPage.getParameters().put('proposalIds', String.join(allProposalIds, ','));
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

    /**
     * @description Generates the visible pages map based on multiple policies.
     *              riskOverview: visible if ANY policy type is in the eligible set
     *                            OR department is Commercial.
     *              crossSell:    visible only if exactly one of Personal Auto / Homeowners
     *                            is present (XOR) AND department is Personal.
     * @param policyIds The list of policy IDs
     * @return Map<String, Boolean> The visible pages map
     */
    private static Map<String, Boolean> generateVisiblePagesMap(List<String> policyIds) {
        Map<String, Boolean> visibleProposalPages = new Map<String, Boolean>();

        if (policyIds == null || policyIds.isEmpty()) {
            return visibleProposalPages;
        }

        // Query all policies
        List<VRNA__Policy__c> policies = [
            SELECT Id, VRNA__Policy_Type__c, VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds
        ];

        if (policies.isEmpty()) {
            return visibleProposalPages;
        }

        // Both policies share the same account, so department is the same — use first
        String department = policies[0].VRNA__Department__c;

        // Collect all policy types across the selected policies
        Set<String> policyTypesInList = new Set<String>();
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Policy_Type__c != null) {
                policyTypesInList.add(policy.VRNA__Policy_Type__c);
            }
        }

        Set<String> riskOverviewEligiblePolicyTypes = new Set<String>{
            'Personal Auto',
            'Homeowners',
            'Personal Umbrella'
        };

        // riskOverview: show if ANY policy type qualifies OR department is Commercial
        Boolean hasRiskOverviewEligibleType = false;
        for (String pt : policyTypesInList) {
            if (riskOverviewEligiblePolicyTypes.contains(pt)) {
                hasRiskOverviewEligibleType = true;
                break;
            }
        }
        Boolean showRiskOverview = hasRiskOverviewEligibleType || department == 'Commercial';

        // crossSell: show only if exactly one of Personal Auto / Homeowners is present (XOR)
        // AND department is Personal
        Boolean hasPersonalAuto = policyTypesInList.contains('Personal Auto');
        Boolean hasHomeowners = policyTypesInList.contains('Homeowners');
        Boolean showCrossSell = (hasPersonalAuto != hasHomeowners) && department == 'Personal';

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

    /**
     * @description Generates the merged page preview (PDF) for proposals.
     *              Passes policyIds (comma-separated) to the VF page so it can
     *              render one quote summary section per policy.
     * @param policiesAndProposals Map of policyId -> list of proposalIds
     * @param additionalParams The additional parameters
     * @param contactId The ID of the contact
     * @param docIds The document IDs
     * @param selectedPageSections The selected page sections
     * @return String The merged HTML content
     */
    @AuraEnabled
    public static String generatePagePreview(
        Map<String, List<String>> policiesAndProposals,
        List<Map<String, String>> additionalParams,
        Id contactId,
        Map<String, List<String>> docIds,
        List<String> selectedPageSections
    ) {
        if (policiesAndProposals == null || policiesAndProposals.isEmpty() || contactId == null) {
            return null;
        }

        try {
            List<String> policyIds = new List<String>(policiesAndProposals.keySet());

            // Collect all proposal IDs across all policies
            List<String> allProposalIds = new List<String>();
            for (List<String> ids : policiesAndProposals.values()) {
                allProposalIds.addAll(ids);
            }

            String proposalHtmlContent = fetchVisualForceTemplate(
                contactId,
                String.join(policyIds, ','),
                String.join(allProposalIds, ','),
                selectedPageSections
            );
            return proposalHtmlContent;
        } catch (Exception e) {
            Logger.error('Error fetching Visualforce template: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description Extracts the proposal IDs
     * @param selectedProposals The selected proposals
     * @return List<String> The proposal IDs
     */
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

    /**
     * @description Fetches the Visualforce template for the merged PDF.
     *              Passes policyIds (comma-separated) so the VF page controller
     *              can render one quote summary section per policy.
     * @param contactId The ID of the contact
     * @param policyIds Comma-separated policy IDs
     * @param proposalIds Comma-separated proposal IDs
     * @param selectedPageSections The selected page sections
     * @return String The rendered HTML
     */
    private static String fetchVisualForceTemplate(
        String contactId,
        String policyIds,
        String proposalIds,
        List<String> selectedPageSections
    ) {
        if (Test.isRunningTest()) {
            return '<html><body>Mock Preview Content</body></html>';
        }
        try {
            PageReference vfPage = Page.Proposal_Page;
            vfPage.getParameters().put('contactId', contactId);
            vfPage.getParameters().put('policyIds', policyIds);
            // Keep policyId for backward compat — use the first policy
            vfPage.getParameters().put('policyId', policyIds.split(',')[0]);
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
