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
     * @description Maps homeowners (HO) property quotes from Quote Rush to Proposed Carrier records.
     * This method processes property quotes, filters valid ones, retrieves carrier account mappings,
     * and builds the corresponding Proposed Carrier DTOs.
     *
     * @param container The data container that will hold the proposed carriers
     * @param leadInfo The lead information containing property quotes from Quote Rush
     * @param params Additional parameters including policy ID for mapping
     */
    public static void mapHOToProposedCarriers(
        RI_SFObjectDTO.DataContainer container,
        RI_QuoteRushDTO.LeadInfoDTO leadInfo,
        RI_QuoteRushDTO.LeadInfoWrapper params
    ) {
        if (leadInfo.PropertyQuotes != null) {
            List<RI_QuoteRushDTO.PropertyQuoteDTO> filteredPropertyQuotes = filterPropertyQuotesHO(
                leadInfo.PropertyQuotes
            );

            if (filteredPropertyQuotes.size() == 0) {
                return;
            }

            Set<String> carrierNames = getCarrierNamesHO(filteredPropertyQuotes);
            Map<String, String> carrierAccounts = getCarrierAccounts(carrierNames, params.state);
            if (carrierAccounts.isEmpty()) {
                return;
            }

            container.proposedCarriers = buildProposedCarriersHO(filteredPropertyQuotes, carrierAccounts, params);
        }
    }

    /**
     * @description Filters property quotes to include only valid quotes with premiums greater than zero.
     * Invalid quotes (null or zero premium) are excluded from further processing.
     *
     * @param propertyQuotes List of property quotes to filter
     * @return List<RI_QuoteRushDTO.PropertyQuoteDTO> Filtered list containing only valid property quotes
     */
    private static List<RI_QuoteRushDTO.PropertyQuoteDTO> filterPropertyQuotesHO(
        List<RI_QuoteRushDTO.PropertyQuoteDTO> propertyQuotes
    ) {
        List<RI_QuoteRushDTO.PropertyQuoteDTO> filteredPropertyQuotes = new List<RI_QuoteRushDTO.PropertyQuoteDTO>();
        for (RI_QuoteRushDTO.PropertyQuoteDTO propertyQuote : propertyQuotes) {
            if (propertyQuote.Premium == null || propertyQuote.Premium == 0) {
                continue;
            }
            filteredPropertyQuotes.add(propertyQuote);
        }
        return filteredPropertyQuotes;
    }

    /**
     * @description Extracts unique carrier names from the property quotes.
     * Carrier names are retrieved from the SiteName field of each property quote.
     *
     * @param propertyQuotes List of property quotes to extract carrier names from
     * @return Set<String> Set of unique carrier names found in the property quotes
     */
    private static Set<String> getCarrierNamesHO(List<RI_QuoteRushDTO.PropertyQuoteDTO> propertyQuotes) {
        Set<String> carrierNames = new Set<String>();
        for (RI_QuoteRushDTO.PropertyQuoteDTO propertyQuote : propertyQuotes) {
            if (propertyQuote.SiteName != null) {
                carrierNames.add(propertyQuote.SiteName);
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
        Map<String, String> quoteRushToNaic = getQuoteRushCarrierMappers(carrierNames, state);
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
     * @description Retrieves a map of Quote Rush carrier names to NAIC codes.
     * This method queries the QuoteRush_Carrier_Mapper__mdt custom metadata type
     * to get the NAIC codes for the provided carrier names and state.
     *
     * @param carrierNames Set of carrier names to lookup
     * @param state State code to filter carrier mappings
     * @return Map<String, String> Map of carrier names to their corresponding NAIC codes
     */
    private static Map<String, String> getQuoteRushCarrierMappers(Set<String> carrierNames, String state) {
        if (Test.isRunningTest()) {
            return getMockQuoteRushCarrierMappers(carrierNames);
        }
        Map<String, String> quoteRushToNaic = new Map<String, String>();
        if (!Schema.sObjectType.QuoteRush_Carrier_Mapper__mdt.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access QuoteRush Carrier Mapper records');
        }
        for (QuoteRush_Carrier_Mapper__mdt quoteRushCarrierMapper : [
            SELECT QuoteRush_Carrier_Name__c, NAIC__c, StateCode__c
            FROM QuoteRush_Carrier_Mapper__mdt
            WHERE QuoteRush_Carrier_Name__c IN :carrierNames AND StateCode__c = :state
        ]) {
            quoteRushToNaic.put(quoteRushCarrierMapper.QuoteRush_Carrier_Name__c, quoteRushCarrierMapper.NAIC__c);
        }
        return quoteRushToNaic;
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
     * @description Provides mock carrier account mappings for testing.
     * This method returns predefined mappings when running in test context.
     *
     * @param carrierNames Set of carrier names to lookup
     * @return Map<String, String> Mock map of carrier names to NAIC codes
     */
    private static Map<String, String> getMockQuoteRushCarrierMappers(Set<String> carrierNames) {
        Map<String, String> mockQuoteRushCarrierMappers = new Map<String, String>();
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Account records');
        }
        List<Account> testAccounts = [SELECT Id, Name, VRNA__NAIC__c FROM Account WHERE Name IN :carrierNames];
        for (Account account : testAccounts) {
            mockQuoteRushCarrierMappers.put(account.Name, account.VRNA__NAIC__c);
        }
        return mockQuoteRushCarrierMappers;
    }

    /**
     * @description Builds Proposed Carrier DTOs from filtered property quotes and carrier account mappings.
     * Creates a DTO for each property quote that has a corresponding carrier account mapping,
     * setting appropriate fields like premium, policy term, source, and status.
     *
     * @param propertyQuotes List of filtered property quotes
     * @param carrierAccounts Map of carrier names to Account IDs
     * @param params Parameters containing policy ID and other metadata
     * @return List<RI_SFObjectDTO.ProposedCarrierDTO> List of proposed carrier DTOs ready for processing
     */
    private static List<RI_SFObjectDTO.ProposedCarrierDTO> buildProposedCarriersHO(
        List<RI_QuoteRushDTO.PropertyQuoteDTO> propertyQuotes,
        Map<String, String> carrierAccounts,
        RI_QuoteRushDTO.LeadInfoWrapper params
    ) {
        List<RI_SFObjectDTO.ProposedCarrierDTO> proposedCarriers = new List<RI_SFObjectDTO.ProposedCarrierDTO>();
        for (RI_QuoteRushDTO.PropertyQuoteDTO propertyQuote : propertyQuotes) {
            if (carrierAccounts.containsKey(propertyQuote.SiteName)) {
                RI_SFObjectDTO.ProposedCarrierDTO proposedCarrier = new RI_SFObjectDTO.ProposedCarrierDTO();
                proposedCarrier.carrierAccountId = carrierAccounts.get(propertyQuote.SiteName);
                proposedCarrier.policyId = params.policyId;
                proposedCarrier.policyTerm = '12 months';
                proposedCarrier.premium = propertyQuote.Premium.setScale(2, RoundingMode.HALF_UP);
                proposedCarrier.source = 'QuoteRush';
                proposedCarrier.status = 'Received from Carrier';
                proposedCarriers.add(proposedCarrier);
            }
        }
        return proposedCarriers;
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
            delete [SELECT Id FROM Proposed_Carrier__c WHERE Policy__c = :params.policyId AND Source__c = 'QuoteRush'];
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
