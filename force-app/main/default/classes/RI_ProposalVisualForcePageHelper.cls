/**
 * @description       : Helper class for generating email preview for proposal
 * @author            : Binod
 * @last modified on  : 12-15-2024
 **/
public class RI_ProposalVisualForcePageHelper {
	public Contact contact { get; set; }
	public VRNA__Policy__c policy { get; set; }
	public List<Proposed_Carrier__c> proposals { get; set; }
	public Account user { get; set; }
	public Map<String, Map<String, String>> coverageCarrierPremiumMap { get; set; }
	public List<String> carrierNames { get; set; }
	public Map<String, String> carrierNameVSdocIdsMap { get; set; }

	public RI_ProposalVisualForcePageHelper() {
		initializeParameters();
	}

	private void initializeParameters() {
		String contactId = ApexPages.currentPage().getParameters().get('contactId');
		String policyId = ApexPages.currentPage().getParameters().get('policyId');
		String proposalIds = ApexPages.currentPage().getParameters().get('proposalIds');

		contact = fetchContact(contactId);
		policy = fetchPolicy(policyId);
		user = fetchUserFromPolicy(policy);

		proposals = fetchProposals(proposalIds);
		Map<String, String> docIdsMap = fetchDocumentIds(proposalIds);

		List<Proposed_Coverage__c> coverages = fetchCoverages(proposalIds);
		populateCoverageCarrierData(coverages, docIdsMap);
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
						VRNA__Department__c
					FROM VRNA__Policy__c
					WHERE Id = :policyId
					LIMIT 1
			  ]
			: null;
	}

	private Account fetchUserFromPolicy(VRNA__Policy__c policy) {
		if (policy == null)
			return null;
		String sfUserId = policy.VRNA__Primary_Producer__c != null && policy.VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c != null
			? policy.VRNA__Primary_Producer__r.SF_18_Digit_User_ID__c
			: policy.VRNA__Account_Manager__r.SF_18_Digit_User_ID__c;
		return sfUserId != null ? [SELECT Id, Name, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Email__c, Phone, VRNA__Cell_Phone__c, LinkedIn_Profile_URL__c FROM Account WHERE VRNA__Producers_User_Record__c = :sfUserId LIMIT 1] : null;
	}

	private List<Proposed_Carrier__c> fetchProposals(String proposalIds) {
		if (String.isEmpty(proposalIds))
			return new List<Proposed_Carrier__c>();
		List<String> proposalListIds = proposalIds.split(',');
		return [SELECT Id, Name, Carrier_Name__r.Name, Premium__c FROM Proposed_Carrier__c WHERE Id IN :proposalListIds];
	}

	private Map<String, String> fetchDocumentIds(String proposalIds) {
		Map<String, String> docIdsMap = new Map<String, String>();
		if (String.isEmpty(proposalIds))
			return docIdsMap;
		List<String> proposalListIds = proposalIds.split(',');

		for (String quoteId : proposalListIds) {
			List<RI_VDocFileResponse> documentsResponses = RI_DocumentUploadController.getUploadedDocuments(
				quoteId,
				null,
				null
			);
			if (documentsResponses != null && !documentsResponses.isEmpty()) {
				docIdsMap.put(
					quoteId,
					RI_EmailHelper.getDocumentDownloadUrl(
						'{"docId":"' +
							documentsResponses[0].docId +
							'","fileName":"' +
							documentsResponses[0].fileName +
							'"}'
					)
				);
			}
		}
		return docIdsMap;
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

	private void populateCoverageCarrierData(List<Proposed_Coverage__c> coverages, Map<String, String> docIdsMap) {
		Set<String> carrierSet = new Set<String>();
		coverageCarrierPremiumMap = new Map<String, Map<String, String>>();
		carrierNameVSdocIdsMap = new Map<String, String>();

		for (Proposed_Coverage__c coverage : coverages) {
			String carrierName = coverage.Proposed_Carrier__r?.Carrier_Name__r?.Name;
			String coverageName = coverage.Coverage_Type__c;
			String coverageValue = formatCoverageValue(coverage.Coverage_Value__c, coverage.Value_Type__c);

			if (carrierName == null || coverageName == null)
				continue;

			// Populate carrier document links
			String carrierId = coverage.Proposed_Carrier__c;
			carrierNameVSdocIdsMap.put(carrierName, docIdsMap.containsKey(carrierId) ? docIdsMap.get(carrierId) : '-');

			carrierSet.add(carrierName);

			// Populate coverage map
			if (!coverageCarrierPremiumMap.containsKey(coverageName)) {
				coverageCarrierPremiumMap.put(coverageName, new Map<String, String>());
			}
			coverageCarrierPremiumMap.get(coverageName).put(carrierName, coverageValue);
		}

		normalizeCarrierPremiumData(carrierSet);
		carrierNames = new List<String>(carrierSet);
		carrierNames.sort();
	}

	private String formatCoverageValue(String value, String valueType) {
		if (String.isEmpty(valueType))
			return value;
		return valueType.equalsIgnoreCase('Currency')
			? '$' + value
			: (valueType.equalsIgnoreCase('Percentage') ? value + '%' : value);
	}

	private void normalizeCarrierPremiumData(Set<String> carrierSet) {
		for (String coverageName : coverageCarrierPremiumMap.keySet()) {
			Map<String, String> carrierPremiumMap = coverageCarrierPremiumMap.get(coverageName);
			for (String carrierName : carrierSet) {
				if (!carrierPremiumMap.containsKey(carrierName)) {
					carrierPremiumMap.put(carrierName, '-');
				}
			}
		}
	}

	@AuraEnabled
	public static String generatePagePreview(
		List<Map<String, String>> selectedProposals,
		List<Map<String, String>> additionalParams,
		String policyId,
		Id contactId,
		Map<String, List<String>> docIds
	) {
		return mergeTemplate(selectedProposals, additionalParams, policyId, contactId);
	}

	private static String mergeTemplate(
		List<Map<String, String>> selectedProposals,
		List<Map<String, String>> additionalParams,
		Id policyId,
		Id contactId
	) {
		if (isInvalidInput(selectedProposals, additionalParams, policyId, contactId))
			return null;

		try {
			List<String> proposalIds = extractProposalIds(selectedProposals);
			String proposalHtmlContent = fetchVisualForceTemplate(contactId, policyId, String.join(proposalIds, ','));
			return proposalHtmlContent != null ? proposalHtmlContent : null;
		} catch (Exception e) {
			throw new AuraHandledException(e.getMessage());
		}
	}

	private static Boolean isInvalidInput(
		List<Map<String, String>> selectedProposals,
		List<Map<String, String>> additionalParams,
		Id policyId,
		Id contactId
	) {
		return selectedProposals == null ||
			selectedProposals.isEmpty() ||
			additionalParams == null ||
			policyId == null ||
			contactId == null;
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

	private static String fetchVisualForceTemplate(String contactId, String policyId, String proposalIds) {
		try {
			PageReference vfPage = Page.Proposal_Page;
			vfPage.getParameters().put('contactId', contactId);
			vfPage.getParameters().put('policyId', policyId);
			vfPage.getParameters().put('proposalIds', proposalIds);
			Blob htmlBlob = vfPage.getContent();
			return htmlBlob.toString();
		} catch (Exception e) {
			System.debug('Error fetching Visualforce template: ' + e.getMessage());
		}
		return null;
	}
}
