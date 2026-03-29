/**
 * @description Controller for the Quick Create Proposal LWC
 *              Fetches Proposed_Carrier__c records for multiple policies
 * @author Renegade Insurance
 */
@SuppressWarnings(
    'PMD.CognitiveComplexity, PMD.CyclomaticComplexity, PMD.NcssMethodCount, PMD.StdCyclomaticComplexity, PMD.ApexCRUDViolation'
)
public with sharing class RI_QuickCreateProposalController {
    /**
     * @description Fetches policy details for the given policy IDs
     * @param policyIds List of Policy IDs to fetch details for
     * @return List of Policy records with key fields
     */
    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getPolicyDetails(List<Id> policyIds) {
        if (policyIds == null || policyIds.isEmpty()) {
            return new List<VRNA__Policy__c>();
        }

        try {
            return [
                SELECT
                    Id,
                    Name,
                    VRNA__Policy_Type__c,
                    VRNA__Effective_Date__c,
                    VRNA__Account__c,
                    VRNA__Account__r.Name,
                    VRNA__Department__c,
                    VRNA__Policy_Issuing_State_picklist__c,
                    CreatedDate
                FROM VRNA__Policy__c
                WHERE Id IN :policyIds
                ORDER BY CreatedDate ASC
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching policy details: ' + e.getMessage());
        }
    }

    /**
     * @description Fetches all Proposed_Carrier__c records for the given policy IDs
     * @param policyIds List of Policy IDs to fetch proposals for
     * @return Map of Policy ID to List of Proposed_Carrier__c records
     */
    @AuraEnabled
    public static Map<Id, List<Proposed_Carrier__c>> getProposalsForPolicies(List<Id> policyIds) {
        Map<Id, List<Proposed_Carrier__c>> proposalsByPolicy = new Map<Id, List<Proposed_Carrier__c>>();

        if (policyIds == null || policyIds.isEmpty()) {
            return proposalsByPolicy;
        }

        // Initialize empty lists for each policy
        for (Id policyId : policyIds) {
            proposalsByPolicy.put(policyId, new List<Proposed_Carrier__c>());
        }

        try {
            // Query all proposals for the given policies
            List<Proposed_Carrier__c> proposals = [
                SELECT
                    Id,
                    Name,
                    Policy__c,
                    Carrier_Name__c,
                    Carrier_Name__r.Name,
                    Carrier_Name__r.Carrier_Short_Name__c,
                    Carrier_Name__r.VRNA__Company_Logo_URL__c,
                    Billing_Company__c,
                    Billing_Company__r.Name,
                    Premium__c,
                    Policy_Term__c,
                    Status__c,
                    Comments__c,
                    Competitive_Quote_Flag__c,
                    CreatedDate
                FROM Proposed_Carrier__c
                WHERE Policy__c IN :policyIds
                ORDER BY CreatedDate DESC
            ];

            // Group proposals by policy
            for (Proposed_Carrier__c proposal : proposals) {
                if (proposalsByPolicy.containsKey(proposal.Policy__c)) {
                    proposalsByPolicy.get(proposal.Policy__c).add(proposal);
                }
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching proposals: ' + e.getMessage());
        }

        return proposalsByPolicy;
    }

    /**
     * @description Creates a new Proposed_Carrier__c (Quote) record
     * @param quoteData Map containing quote field values
     * @return ID of the created quote
     */
    @AuraEnabled
    public static String createQuote(Map<String, String> quoteData) {
        try {
            Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();

            if (quoteData.containsKey('Status__c') && isNotNullOrEmpty(quoteData.get('Status__c'))) {
                proposedCarrier.Status__c = quoteData.get('Status__c');
            }
            if (quoteData.containsKey('Carrier_Name__c') && isNotNullOrEmpty(quoteData.get('Carrier_Name__c'))) {
                proposedCarrier.Carrier_Name__c = (Id) quoteData.get('Carrier_Name__c').trim();
            } else {
                throw new AuraHandledException('Issuing Carrier is required');
            }
            if (quoteData.containsKey('Billing_Company__c') && isNotNullOrEmpty(quoteData.get('Billing_Company__c'))) {
                proposedCarrier.Billing_Company__c = (Id) quoteData.get('Billing_Company__c').trim();
            }
            if (quoteData.containsKey('Policy__c') && isNotNullOrEmpty(quoteData.get('Policy__c'))) {
                proposedCarrier.Policy__c = (Id) quoteData.get('Policy__c').trim();
            } else {
                throw new AuraHandledException('Policy is required');
            }
            if (quoteData.containsKey('Premium__c') && isNotNullOrEmpty(quoteData.get('Premium__c'))) {
                proposedCarrier.Premium__c = Decimal.valueOf(quoteData.get('Premium__c').trim());
            }
            if (quoteData.containsKey('Policy_Term__c') && isNotNullOrEmpty(quoteData.get('Policy_Term__c'))) {
                proposedCarrier.Policy_Term__c = quoteData.get('Policy_Term__c').trim();
            }
            if (quoteData.containsKey('Comments__c') && isNotNullOrEmpty(quoteData.get('Comments__c'))) {
                proposedCarrier.Comments__c = quoteData.get('Comments__c').trim();
            }

            insert proposedCarrier;
            return proposedCarrier.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating quote: ' + e.getMessage());
        }
    }

    /**
     * @description Updates an existing Proposed_Carrier__c (Quote) record
     * @param quoteData Map containing quote field values including Id
     * @return ID of the updated quote
     */
    @AuraEnabled
    public static String updateQuote(Map<String, Object> quoteData) {
        try {
            if (!quoteData.containsKey('Id')) {
                throw new AuraHandledException('Quote Id is required for update');
            }

            Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c(Id = (Id) quoteData.get('Id'));

            if (
                quoteData.containsKey('Carrier_Name__c') && isNotNullOrEmpty((String) quoteData.get('Carrier_Name__c'))
            ) {
                proposedCarrier.Carrier_Name__c = (Id) quoteData.get('Carrier_Name__c');
            }
            if (quoteData.containsKey('Billing_Company__c')) {
                String billingCompany = (String) quoteData.get('Billing_Company__c');
                proposedCarrier.Billing_Company__c = isNotNullOrEmpty(billingCompany) ? (Id) billingCompany : null;
            }
            if (quoteData.containsKey('Premium__c') && isNotNullOrEmpty((String) quoteData.get('Premium__c'))) {
                proposedCarrier.Premium__c = Decimal.valueOf((String) quoteData.get('Premium__c'));
            }
            if (quoteData.containsKey('Policy_Term__c') && isNotNullOrEmpty((String) quoteData.get('Policy_Term__c'))) {
                proposedCarrier.Policy_Term__c = (String) quoteData.get('Policy_Term__c');
            }
            if (quoteData.containsKey('Comments__c')) {
                proposedCarrier.Comments__c = (String) quoteData.get('Comments__c');
            }
            if (quoteData.containsKey('Status__c') && isNotNullOrEmpty((String) quoteData.get('Status__c'))) {
                proposedCarrier.Status__c = (String) quoteData.get('Status__c');
            }

            update proposedCarrier;
            return proposedCarrier.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Error updating quote: ' + e.getMessage());
        }
    }

    /**
     * @description Deletes a Proposed_Carrier__c (Quote) record
     * @param proposalId ID of the quote to delete
     */
    @AuraEnabled
    public static void deleteProposal(String proposalId) {
        try {
            // First, delete related Proposed_Coverage__c records
            List<Proposed_Coverage__c> relatedCoverages = [
                SELECT Id
                FROM Proposed_Coverage__c
                WHERE Proposed_Carrier__c = :proposalId
            ];

            if (!relatedCoverages.isEmpty()) {
                delete relatedCoverages;
            }

            // Then delete the Proposed_Carrier__c record
            Proposed_Carrier__c proposalToDelete = [
                SELECT Id
                FROM Proposed_Carrier__c
                WHERE Id = :proposalId
                LIMIT 1
            ];

            delete proposalToDelete;
        } catch (Exception e) {
            throw new AuraHandledException('Error deleting quote: ' + e.getMessage());
        }
    }

    /**
     * @description Creates or updates Proposed_Coverage__c records for a quote
     * @param coverages List of coverage data maps
     * @param quoteId ID of the parent quote
     * @param action 'insert' or 'update'
     */
    @AuraEnabled
    public static void createOrUpdateCoverages(List<Map<String, String>> coverages, Id quoteId, String action) {
        List<Proposed_Coverage__c> proposedCoverages = new List<Proposed_Coverage__c>();

        for (Map<String, String> coverage : coverages) {
            Proposed_Coverage__c proposedCoverage = new Proposed_Coverage__c();

            if (coverage.containsKey('Coverage_Type__c') && isNotNullOrEmpty(coverage.get('Coverage_Type__c'))) {
                proposedCoverage.Coverage_Type__c = coverage.get('Coverage_Type__c');
            }
            if (coverage.containsKey('Coverage_Value__c') && isNotNullOrEmpty(coverage.get('Coverage_Value__c'))) {
                proposedCoverage.Coverage_Value__c = coverage.get('Coverage_Value__c');
            }
            if (coverage.containsKey('Option__c') && isNotNullOrEmpty(coverage.get('Option__c'))) {
                proposedCoverage.Option__c = coverage.get('Option__c');
            }
            if (coverage.containsKey('Id') && isNotNullOrEmpty(coverage.get('Id'))) {
                proposedCoverage.Id = coverage.get('Id');
            }
            if (action != null && action == 'insert') {
                proposedCoverage.Proposed_Carrier__c = quoteId;
            }

            proposedCoverages.add(proposedCoverage);
        }

        if (!proposedCoverages.isEmpty()) {
            if (action == 'insert') {
                insert proposedCoverages;
            } else if (action == 'update') {
                update proposedCoverages;
            }
        }
    }

    /**
     * @description Retrieves Proposed_Coverage__c records for a quote
     * @param quoteId ID of the quote
     * @return List of coverage records
     */
    @AuraEnabled
    public static List<Proposed_Coverage__c> getCoverages(String quoteId) {
        if (String.isBlank(quoteId)) {
            return new List<Proposed_Coverage__c>();
        }

        try {
            return [
                SELECT Id, Option__c, Coverage_Type__c, Coverage_Value__c, Value_Type__c
                FROM Proposed_Coverage__c
                WHERE Proposed_Carrier__c = :quoteId
                ORDER BY CreatedDate ASC
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching coverages: ' + e.getMessage());
        }
    }

    /**
     * @description Deletes Proposed_Coverage__c records by IDs
     * @param coverageIds List of coverage IDs to delete
     */
    @AuraEnabled
    public static void deleteCoverages(List<String> coverageIds) {
        if (coverageIds == null || coverageIds.isEmpty()) {
            return;
        }

        try {
            List<Proposed_Coverage__c> coveragesToDelete = [
                SELECT Id
                FROM Proposed_Coverage__c
                WHERE Id IN :coverageIds
            ];

            if (!coveragesToDelete.isEmpty()) {
                delete coveragesToDelete;
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error deleting coverages: ' + e.getMessage());
        }
    }

    /**
     * @description Fetches document metadata for a given quote ID from VDocs (non-cacheable)
     *              Used by the Quick Create Proposal table to populate the File column fresh on each load.
     * @param quoteId ID of the Proposed_Carrier__c record
     * @return List of document search response DTOs
     */
    @AuraEnabled
    public static List<RI_SynergyDocumentSearchResponseDto> getQuoteDocuments(Id quoteId) {
        if (quoteId == null) {
            return new List<RI_SynergyDocumentSearchResponseDto>();
        }
        try {
            return RI_DocumentUploadController.searchDocuments(quoteId, 'QUOTE', null);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching documents: ' + e.getMessage());
        }
    }

    /**
     * @description Helper method to check if a string is not null or empty
     * @param value string value
     * @return boolean return
     */
    private static Boolean isNotNullOrEmpty(String value) {
        return value != null && !String.isEmpty(value) && value != '';
    }
}
