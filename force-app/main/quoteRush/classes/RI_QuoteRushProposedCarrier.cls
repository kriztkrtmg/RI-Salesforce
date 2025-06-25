/**
 * @description Utility class for handling Quote Rush Proposed Carrier operations.
 * This class manages the mapping of Quote Rush property quotes to Salesforce Proposed Carrier records,
 * including filtering quotes, retrieving carrier account mappings, and performing DML operations.
 */
public with sharing class RI_QuoteRushProposedCarrier {
    private static final Id CARRIER_ACCOUNT_RT_ID = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();

    /**
     * @description Maps home and auto quotes from Quote Rush to Proposed Carrier records.
     * This method processes quotes, filters valid ones, retrieves carrier account mappings,
     * and builds the corresponding Proposed Carrier DTOs.
     *
     * @param container The data container that will hold the proposed carriers
     * @param leadInfo The lead information containing quotes from Quote Rush
     * @param params Additional parameters including policy ID for mapping
     */
    public static void mapToProposedCarriers(
        RI_SFObjectDTO.DataContainer container,
        RI_QuoteRushDTO.LeadInfoDTO leadInfo,
        RI_QuoteRushDTO.LeadInfoWrapper params
    ) {
        List<RI_QuoteRushDTO.QuoteDTO> quotesToProcess = RI_QuoteRushHelper.getQuotesToProcess(
            leadInfo,
            params.policyType
        );
        if (quotesToProcess != null) {
            List<RI_QuoteRushDTO.QuoteDTO> filteredQuotes = filterQuotes(quotesToProcess);
            if (filteredQuotes.size() == 0) {
                return;
            }
            Set<String> carrierNames = getCarrierNames(filteredQuotes);
            Map<String, String> carrierAccounts = getCarrierAccounts(carrierNames, params.state);
            if (carrierAccounts.isEmpty()) {
                return;
            }
            String policyTerm = getPolicyTerm(leadInfo, params.policyType);
            List<RI_SFObjectDTO.ProposedCarrierDTO> proposedCarriers = buildProposedCarriers(
                filteredQuotes,
                carrierAccounts,
                params
            );
            container.proposedCarriers = populatePolicyTerm(proposedCarriers, policyTerm);
        }
    }

    /**
     * @description Filters quotes to include only valid quotes with premiums greater than zero.
     * Invalid quotes (null or zero premium) are excluded from further processing.
     *
     * @param quotes List of property quotes to filter
     * @return List<RI_QuoteRushDTO.QuoteDTO> Filtered list containing only valid quotes
     */
    private static List<RI_QuoteRushDTO.QuoteDTO> filterQuotes(List<RI_QuoteRushDTO.QuoteDTO> quotes) {
        List<RI_QuoteRushDTO.QuoteDTO> filteredQuotes = new List<RI_QuoteRushDTO.QuoteDTO>();
        for (RI_QuoteRushDTO.QuoteDTO quote : quotes) {
            if (quote.Premium == null || quote.Premium == 0) {
                continue;
            }
            filteredQuotes.add(quote);
        }
        return filteredQuotes;
    }

    /**
     * @description Extracts unique carrier names from the quotes.
     * Carrier names are retrieved from the SiteName field of each quote.
     *
     * @param quotes List of policy quotes to extract carrier names from
     * @return Set<String> Set of unique carrier names found in the policy quotes
     */
    private static Set<String> getCarrierNames(List<RI_QuoteRushDTO.QuoteDTO> quotes) {
        Set<String> carrierNames = new Set<String>();
        for (RI_QuoteRushDTO.QuoteDTO quote : quotes) {
            if (quote.SiteName != null) {
                carrierNames.add(quote.SiteName);
            }
        }
        return carrierNames;
    }

    /**
     * @description Retrieves carrier account mappings from custom metadata.
     * Queries the QuoteRush_Carrier_Mapper__mdt custom metadata type to get Account IDs
     * corresponding to the provided carrier names.
     *
     * @param carrierNames Set of carrier names to lookup
     * @param state State code to filter carrier mappings
     * @return Map<String, String> Map of carrier names to their corresponding Account IDs
     */
    private static Map<String, String> getCarrierAccounts(Set<String> carrierNames, String state) {
        Map<String, String> carrierAccounts = new Map<String, String>();
        Map<String, String> quoteRushToNaic = RI_QuoteRushHelper.getQuoteRushCarrierMappers(carrierNames, state);
        if (quoteRushToNaic.isEmpty()) {
            return carrierAccounts;
        }
        Map<String, Id> naicToAccountMap = getNaicToAccountMap(new Set<String>(quoteRushToNaic.values()));
        if (naicToAccountMap.isEmpty()) {
            return carrierAccounts;
        }
        for (String carrierName : quoteRushToNaic.keySet()) {
            carrierAccounts.put(carrierName, naicToAccountMap.get(quoteRushToNaic.get(carrierName)));
        }
        return carrierAccounts;
    }

    /**
     * @description Retrieves a map of NAIC codes to Account IDs for carrier accounts.
     * This method queries the Account object to find records with the specified NAIC codes
     * and the CARRIER_ACCOUNT_RT_ID record type.
     *
     * @param naicSet Set of NAIC codes to lookup
     * @return Map<String, Id> Map of NAIC codes to their corresponding Account IDs
     */
    private static Map<String, Id> getNaicToAccountMap(Set<String> naicSet) {
        Map<String, Id> naicToAccountMap = new Map<String, Id>();
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Account records');
        }
        for (Account account : [
            SELECT Id, Name, VRNA__NAIC__c
            FROM Account
            WHERE VRNA__NAIC__c IN :naicSet AND RecordTypeId = :CARRIER_ACCOUNT_RT_ID
            ORDER BY CreatedDate
        ]) {
            naicToAccountMap.put(account.VRNA__NAIC__c, account.Id);
        }
        return naicToAccountMap;
    }

    /**
     * @description Builds Proposed Carrier DTOs from filtered property quotes and carrier account mappings.
     * Creates a DTO for each property quote that has a corresponding carrier account mapping,
     * setting appropriate fields like premium, policy term, source, and status.
     *
     * @param quotes List of filtered property quotes
     * @param carrierAccounts Map of carrier names to Account IDs
     * @param params Parameters containing policy ID and other metadata
     * @return List<RI_SFObjectDTO.ProposedCarrierDTO> List of proposed carrier DTOs ready for processing
     */
    private static List<RI_SFObjectDTO.ProposedCarrierDTO> buildProposedCarriers(
        List<RI_QuoteRushDTO.QuoteDTO> quotes,
        Map<String, String> carrierAccounts,
        RI_QuoteRushDTO.LeadInfoWrapper params
    ) {
        List<RI_SFObjectDTO.ProposedCarrierDTO> proposedCarriers = new List<RI_SFObjectDTO.ProposedCarrierDTO>();
        for (RI_QuoteRushDTO.QuoteDTO quote : quotes) {
            if (carrierAccounts.containsKey(quote.SiteName)) {
                RI_SFObjectDTO.ProposedCarrierDTO proposedCarrier = new RI_SFObjectDTO.ProposedCarrierDTO();
                proposedCarrier.carrierAccountId = carrierAccounts.get(quote.SiteName);
                proposedCarrier.policyId = params.policyId;
                proposedCarrier.premium = quote.Premium.setScale(2, RoundingMode.HALF_UP);
                proposedCarrier.source = 'QuoteRush';
                proposedCarrier.status = 'Received from Carrier';
                proposedCarriers.add(proposedCarrier);
            }
        }
        return proposedCarriers;
    }

    /**
     * @description Populates the policy term for the proposed carriers
     * @param proposedCarriers The list of proposed carriers to populate
     * @param policyTerm The policy term to populate
     * @return List<RI_SFObjectDTO.ProposedCarrierDTO> The list of proposed carriers with the policy term populated
     */
    private static List<RI_SFObjectDTO.ProposedCarrierDTO> populatePolicyTerm(
        List<RI_SFObjectDTO.ProposedCarrierDTO> proposedCarriers,
        String policyTerm
    ) {
        if (proposedCarriers != null) {
            for (RI_SFObjectDTO.ProposedCarrierDTO proposedCarrier : proposedCarriers) {
                proposedCarrier.policyTerm = policyTerm;
            }
            return proposedCarriers;
        }
        return null;
    }

    /**
     * @description Retrieves the policy term based on the policy type
     * @param leadInfo The lead information containing quotes from Quote Rush
     * @param policyType The policy type to process
     * @return String The policy term
     */
    private static String getPolicyTerm(RI_QuoteRushDTO.LeadInfoDTO leadInfo, String policyType) {
        if (policyType == 'Personal Auto') {
            return leadInfo.AutoPolicy.CurrentPolicyTerm;
        }
        return '12 Month';
    }

    /**
     * @description Deletes existing Quote Rush proposed carriers and creates new ones.
     * This method performs a complete refresh of proposed carriers for a given policy,
     * removing all existing Quote Rush sourced records and inserting the new ones.
     * Includes proper security checks for object access permissions.
     *
     * @param proposedCarriers List of new Proposed Carrier records to insert
     * @param params Parameters containing policy ID for identifying records to delete
     * @throws SecurityException if user lacks sufficient permissions for DML operations
     */
    public static void deleteAndCreateProposedCarriers(
        List<Proposed_Carrier__c> proposedCarriers,
        RI_QuoteRushDTO.LeadInfoWrapper params
    ) {
        if (proposedCarriers != null) {
            if (
                !Schema.sObjectType.Proposed_Carrier__c.isAccessible() &&
                !Schema.sObjectType.Proposed_Carrier__c.isDeletable()
            ) {
                throw new SecurityException('Insufficient permissions to access Proposed Carrier records');
            }
            delete [
                SELECT Id
                FROM Proposed_Carrier__c
                WHERE Policy__c = :params.policyId AND Source__c = 'QuoteRush' AND Status__c != 'Won'
            ];
            if (
                !Schema.sObjectType.Proposed_Carrier__c.isAccessible() &&
                !Schema.sObjectType.Proposed_Carrier__c.isCreateable()
            ) {
                throw new SecurityException('Insufficient permissions to access Proposed Carrier records');
            }
            insert proposedCarriers;
        }
    }
}
