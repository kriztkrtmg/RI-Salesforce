/**
 * @description Utility class for mapping DTO objects to Salesforce record objects.
 *              This class provides field mapping functionality to convert RI_SFObjectDTO
 *              structures into their corresponding Salesforce record formats.
 */
public class RI_SFObjectDtoFieldMapper {
    /**
     * @description Main processor method that converts a DataContainer DTO into Salesforce records.
     * @param data The DataContainer DTO containing information to be converted
     * @return Map<String, Object> A map where keys are Salesforce object names and values are
     *         either single records or lists of records ready for DML operations
     */
    public static Map<String, Object> processor(RI_SFObjectDTO.DataContainer data) {
        Map<String, Object> salesforceRecords = new Map<String, Object>();

        if (data.policy != null) {
            VRNA__Policy__c policyRecord = RI_SFObjectDtoPolicyFieldMapper.doMap(data.policy);
            salesforceRecords.put('VRNA__Policy__c', policyRecord);
        }

        if (data.account != null) {
            Account accountRecord = RI_SFObjectDtoAccountFieldMapper.doMap(data.account);
            salesforceRecords.put('Account', accountRecord);
        }

        if (data.plCoverage != null) {
            VRNA__PL_Coverage_Options__c plCoverageRecord = RI_SFObjectDtoPLCoverageFieldMapper.doMap(data.plCoverage);
            salesforceRecords.put('VRNA__PL_Coverage_Options__c', plCoverageRecord);
        }

        if (data.property != null) {
            Property__c propertyRecord = RI_SFObjectDtoPropertyFieldMapper.doMap(data.property);
            salesforceRecords.put('Property__c', propertyRecord);
        }

        if (data.proposedCarriers != null) {
            List<Proposed_Carrier__c> proposedCarrierRecords = new List<Proposed_Carrier__c>();
            for (RI_SFObjectDTO.ProposedCarrierDTO proposedCarrier : data.proposedCarriers) {
                Proposed_Carrier__c proposedCarrierRecord = RI_SFObjectDtoProposedCarrierFieldMapper.doMap(
                    proposedCarrier
                );
                proposedCarrierRecords.add(proposedCarrierRecord);
            }
            salesforceRecords.put('Proposed_Carrier__c', proposedCarrierRecords);
        }

        if (data.quoteResponses != null) {
            List<Quote_Response__c> quoteResponseRecords = populateQuoteResponse(data.quoteResponses);
            salesforceRecords.put('Quote_Response__c', quoteResponseRecords);
        }

        if (data.policies != null) {
            List<VRNA__Policy__c> policyRecords = populatePolicy(data.policies);
            salesforceRecords.put('VRNA__Policy__c', policyRecords);
        }

        return salesforceRecords;
    }

    /**
     * @description Populates Quote_Response__c records from a list of QuoteResponseDTO objects.
     * @param quoteResponses The list of QuoteResponseDTO objects to populate from
     * @return List<Quote_Response__c> A list of Quote_Response__c records
     */
    private static List<Quote_Response__c> populateQuoteResponse(List<RI_SFObjectDTO.QuoteResponseDTO> quoteResponses) {
        List<Quote_Response__c> quoteResponseRecords = new List<Quote_Response__c>();
        for (RI_SFObjectDTO.QuoteResponseDTO quoteResponse : quoteResponses) {
            Quote_Response__c quoteResponseRecord = RI_SFObjectDtoQuoteResponseMapper.doMap(quoteResponse);
            quoteResponseRecords.add(quoteResponseRecord);
        }
        return quoteResponseRecords;
    }

    /**
     * @description Populates VRNA__Policy__c records from a list of PolicyDTO objects.
     * @param policies The list of PolicyDTO objects to populate from
     * @return List<VRNA__Policy__c> A list of VRNA__Policy__c records
     */
    private static List<VRNA__Policy__c> populatePolicy(List<RI_SFObjectDTO.PolicyDTO> policies) {
        List<VRNA__Policy__c> policyRecords = new List<VRNA__Policy__c>();
        for (RI_SFObjectDTO.PolicyDTO policy : policies) {
            VRNA__Policy__c policyRecord = RI_SFObjectDtoPolicyFieldMapper.doMap(policy);
            policyRecords.add(policyRecord);
        }
        return policyRecords;
    }
}
