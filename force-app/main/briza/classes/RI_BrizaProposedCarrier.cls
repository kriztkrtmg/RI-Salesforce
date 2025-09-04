/**
 * @description Utility class for processing Briza quote responses and mapping them to Salesforce Proposed Carrier records.
 * This class handles the conversion of external Briza quote data into internal Salesforce data structures,
 * including carrier mapping, premium calculations, and record management.
 *
 * @author Christopher Thokar
 */
public with sharing class RI_BrizaProposedCarrier {
    private static final Id CARRIER_ACCOUNT_RT_ID = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Carrier_Broker_Billing_Company')
        .getRecordTypeId();

    /**
     * @description Main method to process Briza quote response and convert to Proposed Carrier DTOs.
     * This method orchestrates the entire mapping process including filtering quotes, mapping carriers,
     * and building the final DTO list.
     *
     * @param container Data container with additional context information
     * @param quoteResponse The Briza quote response containing quote data and policy information
     * @return List<RI_SFObjectDTO.ProposedCarrierDTO> List of mapped proposed carrier DTOs, null if no valid quotes found
     */
    public static List<RI_SFObjectDTO.ProposedCarrierDTO> mapToProposedCarriers(
        RI_SFObjectDTO.DataContainer container,
        RI_BrizaDTO.QuoteResponseDTO quoteResponse
    ) {
        List<RI_BrizaDTO.QuoteDTO> filteredQuotes = filterQuotes(quoteResponse.data);
        if (filteredQuotes.size() == 0) {
            return null;
        }
        Set<String> carrierNames = getCarrierNames(filteredQuotes);
        Map<String, Map<String, Object>> carrierAccounts = getCarrierAccounts(carrierNames);
        if (carrierAccounts.isEmpty()) {
            return null;
        }
        List<RI_SFObjectDTO.ProposedCarrierDTO> proposedCarriers = buildProposedCarriers(
            filteredQuotes,
            carrierAccounts,
            quoteResponse.policyId
        );
        return proposedCarriers;
    }

    /**
     * @description Filters out quotes with null or zero premium values.
     * Only quotes with valid premium amounts are considered for further processing.
     *
     * @param quotes List of raw quote data from Briza
     * @return List<RI_BrizaDTO.QuoteDTO> Filtered list containing only quotes with valid premiums
     */
    private static List<RI_BrizaDTO.QuoteDTO> filterQuotes(List<RI_BrizaDTO.QuoteDTO> quotes) {
        List<RI_BrizaDTO.QuoteDTO> filteredQuotes = new List<RI_BrizaDTO.QuoteDTO>();
        for (RI_BrizaDTO.QuoteDTO quote : quotes) {
            if (String.isBlank(quote.policyPremium)) {
                continue;
            }
            Decimal premium = Decimal.valueOf(quote.policyPremium);
            if (premium == null || premium == 0) {
                continue;
            }
            filteredQuotes.add(quote);
        }
        return filteredQuotes;
    }

    /**
     * @description Extracts unique carrier names from the filtered quotes.
     *
     * @param quotes List of filtered quotes with valid premiums
     * @return Set<String> Set of unique carrier names found in the quotes
     */
    private static Set<String> getCarrierNames(List<RI_BrizaDTO.QuoteDTO> quotes) {
        Set<String> carrierNames = new Set<String>();
        for (RI_BrizaDTO.QuoteDTO quote : quotes) {
            if (quote.carrierName != null) {
                carrierNames.add(quote.carrierName);
            }
        }
        return carrierNames;
    }

    /**
     * @description Maps Briza carrier names to Salesforce Account IDs through NAIC codes.
     * This method performs a two-step mapping: Briza names -> NAIC codes -> Account IDs.
     *
     * @param carrierNames Set of carrier names from Briza quotes
     * @return Map<String, String> Map of carrier names to corresponding Salesforce Account IDs
     *
     * @throws SecurityException If user lacks permissions to access Account records
     */
    private static Map<String, Map<String, Object>> getCarrierAccounts(Set<String> carrierNames) {
        Map<String, Map<String, Object>> carrierAccounts = new Map<String, Map<String, Object>>();
        Map<String, String> brizaToNaic = RI_BrizaHelper.getBrizaCarrierMappers(carrierNames);
        if (brizaToNaic.isEmpty()) {
            return carrierAccounts;
        }
        Map<String, Map<String, Object>> naicToAccountMap = getNaicToAccountMap(new Set<String>(brizaToNaic.values()));
        if (naicToAccountMap.isEmpty()) {
            return carrierAccounts;
        }
        for (String carrierName : brizaToNaic.keySet()) {
            carrierAccounts.put(carrierName, naicToAccountMap.get(brizaToNaic.get(carrierName)));
        }
        return carrierAccounts;
    }

    /**
     * @description Retrieves Account records based on NAIC codes and maps them for quick lookup.
     * Only considers Accounts with the Carrier/Broker/Billing Company record type.
     *
     * @param naicSet Set of NAIC codes to look up
     * @return Map<String, Id> Map of NAIC codes to Account IDs
     *
     * @throws SecurityException If user lacks read access to Account object
     */
    private static Map<String, Map<String, Object>> getNaicToAccountMap(Set<String> naicSet) {
        Map<String, Map<String, Object>> accountMap = new Map<String, Map<String, Object>>();
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Account records');
        }
        for (Account account : [
            SELECT
                Id,
                Name,
                VRNA__NAIC__c,
                NAIC_Group_Code__c,
                VRNA__Issuing_Carrier__c,
                VRNA__Billing_Company__c,
                VRNA__MGA_Broker_Checkbox__c
            FROM Account
            WHERE
                (VRNA__NAIC__c IN :naicSet
                OR NAIC_Group_Code__c IN :naicSet)
                AND RecordTypeId = :CARRIER_ACCOUNT_RT_ID
            ORDER BY CreatedDate
        ]) {
            String naicOrGroupCode = String.isNotBlank(account.VRNA__NAIC__c)
                ? account.VRNA__NAIC__c
                : account.NAIC_Group_Code__c;
            accountMap.put(
                naicOrGroupCode,
                new Map<String, Object>{
                    'accountId' => account.Id,
                    'issuingCarrier' => account.VRNA__Issuing_Carrier__c,
                    'billingCompany' => account.VRNA__Billing_Company__c,
                    'mgaBroker' => account.VRNA__MGA_Broker_Checkbox__c
                }
            );
        }
        return accountMap;
    }

    /**
     * @description Constructs ProposedCarrierDTO objects from filtered quotes and carrier account mappings.
     * Sets standard values for source ('Briza') and status ('Received from Carrier'),
     * formats premium with 2 decimal places, and converts coverage months to policy term string.
     *
     * @param quotes List of filtered quotes with valid premiums
     * @param carrierAccounts Map of carrier names to Salesforce Account IDs
     * @param policyId The policy ID to associate with the proposed carriers
     * @return List<RI_SFObjectDTO.ProposedCarrierDTO> List of constructed DTO objects ready for processing
     */
    private static List<RI_SFObjectDTO.ProposedCarrierDTO> buildProposedCarriers(
        List<RI_BrizaDTO.QuoteDTO> quotes,
        Map<String, Map<String, Object>> carrierAccounts,
        String policyId
    ) {
        List<RI_SFObjectDTO.ProposedCarrierDTO> proposedCarriers = new List<RI_SFObjectDTO.ProposedCarrierDTO>();
        for (RI_BrizaDTO.QuoteDTO quote : quotes) {
            if (carrierAccounts.containsKey(quote.carrierName)) {
                RI_SFObjectDTO.ProposedCarrierDTO proposedCarrier = new RI_SFObjectDTO.ProposedCarrierDTO();
                proposedCarrier.carrierAccountId = populateCarrier(
                    carrierAccounts.get(quote.carrierName),
                    'issuingCarrier'
                );
                proposedCarrier.billingCompanyId = populateCarrier(
                    carrierAccounts.get(quote.carrierName),
                    'billingCompany'
                );
                proposedCarrier.policyId = policyId;

                // Convert String policyPremium to Decimal and set scale
                Decimal premiumValue = Decimal.valueOf(quote.policyPremium);
                proposedCarrier.premium = premiumValue.setScale(2, RoundingMode.HALF_UP);

                proposedCarrier.source = 'Briza';
                proposedCarrier.status = 'Received from Carrier';

                // Convert Integer monthsOfCoverage to String for concatenation
                proposedCarrier.policyTerm = String.valueOf(quote.monthsOfCoverage);

                proposedCarriers.add(proposedCarrier);
            }
        }
        return proposedCarriers;
    }

    /**
     * @description Populates the carrier for the proposed carrier
     * @param accountInfo The account information containing the carrier
     * @param type The type of carrier to populate
     * @return String The carrier
     */
    private static String populateCarrier(Map<String, Object> accountInfo, String carrierType) {
        Boolean shouldPopulate = false;
        switch on carrierType {
            when 'issuingCarrier' {
                shouldPopulate = (Boolean) accountInfo.get('issuingCarrier');
            }
            when 'billingCompany' {
                shouldPopulate = (Boolean) accountInfo.get('billingCompany') || (Boolean) accountInfo.get('mgaBroker');
            }
            when else {
                shouldPopulate = false;
            }
        }
        return shouldPopulate ? (String) accountInfo.get('accountId') : null;
    }

    /**
     * @description Performs a clean replacement of existing Briza-sourced Proposed Carrier records.
     * First deletes all existing Briza records for the policy (excluding 'Won' status),
     * then inserts the new proposed carriers.
     *
     * @param proposedCarriers List of new Proposed_Carrier__c records to insert
     * @param policyId The policy ID used to identify which records to delete
     *
     * @throws SecurityException If user lacks delete/create permissions on Proposed_Carrier__c object
     */
    public static void deleteAndCreateProposedCarriers(List<Proposed_Carrier__c> proposedCarriers, String policyId) {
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
                WHERE Policy__c = :policyId AND Source__c = 'Briza' AND Status__c != 'Won'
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
