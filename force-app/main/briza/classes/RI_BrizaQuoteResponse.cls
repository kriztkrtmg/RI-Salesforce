/**
 * @description Utility class for saving quote response data to Salesforce.
 * @author Christopher Thokar
 */
public with sharing class RI_BrizaQuoteResponse {
    /**
     * @description Saves quote response data to Salesforce.
     * @param policyId The ID of the policy to save the quote response for
     * @param applicationId The ID of the application to save the quote response for
     * @param quoteResponse The quote response data to save
     */
    public static void saveQuoteResponse(
        String policyId,
        String applicationId,
        RI_BrizaDTO.QuoteResponseDTO quoteResponse
    ) {
        Logger.info('Save Quote Started:');
        RI_SFObjectDTO.DataContainer container = new RI_SFObjectDTO.DataContainer();
        container.quoteResponses = mapToQuoteResponse(quoteResponse.data, policyId, applicationId);
        Map<String, Object> salesforceRecords = RI_SFObjectDtoFieldMapper.processor(container);
        List<Quote_Response__c> quoteResponseRecords = null;
        for (String objectType : salesforceRecords.keySet()) {
            if (!RI_SFObjectDtoUtility.hasObjectAccess(objectType)) {
                Logger.info('User does not have access to object: ' + objectType);
                continue;
            }
            Object recordData = salesforceRecords.get(objectType);
            switch on objectType {
                when 'Quote_Response__c' {
                    quoteResponseRecords = (List<Quote_Response__c>) recordData;
                }
            }
        }
        deleteAndCreateQuoteResponse(policyId, quoteResponseRecords);
        Logger.info('Save Quote Ended:');
        Logger.saveLog();
    }

    /**
     * @description Maps quote response data to a list of QuoteResponseDTO objects.
     * @param quotes The list of quotes to map
     * @param policyId The ID of the policy to save the quote response for
     * @param applicationId The ID of the application to save the quote response for
     * @return List<RI_SFObjectDTO.QuoteResponseDTO> A list of QuoteResponseDTO objects
     */
    private static List<RI_SFObjectDTO.QuoteResponseDTO> mapToQuoteResponse(
        List<RI_BrizaDTO.QuoteDTO> quotes,
        String policyId,
        String applicationId
    ) {
        Logger.info('Map To Quote Response Started:');
        List<RI_SFObjectDTO.QuoteResponseDTO> quoteResponseRecords = new List<RI_SFObjectDTO.QuoteResponseDTO>();
        for (RI_BrizaDTO.QuoteDTO quote : quotes) {
            RI_SFObjectDTO.QuoteResponseDTO quoteResponseRecord = new RI_SFObjectDTO.QuoteResponseDTO();
            quoteResponseRecord.policyId = policyId;
            quoteResponseRecord.transactionId = applicationId;
            quoteResponseRecord.success =
                quote.policyPremium != null &&
                String.isNotBlank(quote.policyPremium) &&
                Decimal.valueOf(quote.policyPremium) > 0;
            quoteResponseRecord.source = 'Briza';
            quoteResponseRecord.name = quote.carrierName + ' - Briza Quote';
            quoteResponseRecord.failedReason = (quote.failures != null && !quote.failures.isEmpty())
                ? quote.failures[0].reason
                : null;
            quoteResponseRecord.carrierName = quote.carrierName;
            quoteResponseRecord.status = quote.status;
            quoteResponseRecords.add(quoteResponseRecord);
        }
        Logger.info('Map To Quote Response Ended: ' + JSON.serialize(quoteResponseRecords));
        return quoteResponseRecords;
    }

    /**
     * @description Deletes and creates Quote_Response__c records.
     * @param policyId The ID of the policy to save the quote response for
     * @param quoteResponseRecords The list of Quote_Response__c records to save
     */
    private static void deleteAndCreateQuoteResponse(String policyId, List<Quote_Response__c> quoteResponseRecords) {
        if (quoteResponseRecords != null) {
            if (
                !Schema.sObjectType.Quote_Response__c.isAccessible() &&
                !Schema.sObjectType.Quote_Response__c.isDeletable()
            ) {
                throw new SecurityException('Insufficient permissions to access Quote Response records');
            }
            delete [
                SELECT Id
                FROM Quote_Response__c
                WHERE Policy_Id__c = :policyId AND Source__c = 'Briza'
            ];
            if (
                !Schema.sObjectType.Quote_Response__c.isAccessible() &&
                !Schema.sObjectType.Quote_Response__c.isCreateable()
            ) {
                throw new SecurityException('Insufficient permissions to access Quote Response records');
            }
            insert quoteResponseRecords;
        }
    }
}
