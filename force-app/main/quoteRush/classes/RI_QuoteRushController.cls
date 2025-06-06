/**
 * @description Controller class for Quote Rush functionality, providing methods to integrate with external Quote Rush API
 * and synchronize lead information with Salesforce records
 * @author Salesforce Team
 * @since 2024
 */
public with sharing class RI_QuoteRushController {
    /**
     * @description Creates a new lead in Quote Rush system for the specified account
     * @param accountId The Salesforce Account ID to create a Quote Rush lead for
     * @return Integer The Quote Rush lead ID if successful, null otherwise
     * @example
     * Integer leadId = RI_QuoteRushController.getQuoteRushLeadId('0011234567890ABC');
     */
    @AuraEnabled
    public static Integer getQuoteRushLeadId(Id accountId) {
        try {
            User currentUser = RI_QuoteRushHelper.getCurrentUser();
            Account relatedAccount = RI_QuoteRushHelper.getAccount(accountId);

            RI_QuoteRushDTO.ClientDTO clientDTO = RI_QuoteRushHelper.createClientDTO(relatedAccount, currentUser);
            RI_QuoteRushDTO.RequestDTO requestDTO = new RI_QuoteRushDTO.RequestDTO();
            requestDTO.Client = clientDTO;
            String leadId = RI_QuoteRushService.createLead(requestDTO);
            if (leadId != null) {
                return Integer.valueOf(leadId);
            }
        } catch (Exception e) {
            Logger.error('Error processing account ' + accountId + ': ' + e.getMessage());
        }
        return null;
    }

    /**
     * @description Synchronizes Quote Rush lead information with Salesforce records, inserts & updates various object records.
     * @param params LeadInfoWrapper containing leadId, policyId, accountId, and policyType for synchronization
     * @return Boolean True if synchronization was successful, false otherwise
     */
    @AuraEnabled
    public static Boolean syncQuoteRushLeadInfo(RI_QuoteRushDTO.LeadInfoWrapper params) {
        try {
            RI_QuoteRushDTO.LeadInfoDTO leadInfo = RI_QuoteRushService.getLeadInfo(params.leadId);
            RI_SFObjectDTO.DataContainer processedData = RI_QuoteRushMapper.processor(leadInfo, params.policyType);
            Map<String, Object> salesforceRecords = RI_SFObjectDtoFieldMapper.processor(processedData);
            List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
            Account accountRecord;

            // Loop through the records and check permissions before performing operations
            for (String key : salesforceRecords.keySet()) {
                if (!RI_QuoteRushHelper.hasObjectAccess(key)) {
                    Logger.info('User does not have access to object: ' + key);
                    continue;
                }

                if (key == 'VRNA__Policy__c') {
                    List<VRNA__Policy__c> policyRecords = (List<VRNA__Policy__c>) salesforceRecords.get(key);
                    if (!policyRecords.isEmpty()) {
                        VRNA__Policy__c policyRecord = policyRecords[0];
                        policyRecord.Id = params.policyId;
                        policiesToUpdate.add(policyRecord);
                    }
                }

                if (key == 'Account') {
                    accountRecord = (Account) salesforceRecords.get(key);
                    accountRecord.Id = params.accountId;
                }
            }

            updatePolicyRecords(policiesToUpdate);
            updateAccountRecord(accountRecord);
            Logger.saveLog();
            return true;
        } catch (Exception e) {
            Logger.error('Error in syncQuoteRushLeadInfo method: ' + e.getMessage());
            Logger.saveLog();
            return false;
        }
    }

    /**
     * @description Updates policy records with security validation
     * @param policiesToUpdate List of policy records to update
     */
    private static void updatePolicyRecords(List<VRNA__Policy__c> policiesToUpdate) {
        if (!policiesToUpdate.isEmpty()) {
            if (
                !Schema.sObjectType.VRNA__Policy__c.isAccessible() && !Schema.sObjectType.VRNA__Policy__c.isUpdateable()
            ) {
                throw new SecurityException('Insufficient permissions to access Policy records');
            }
            update policiesToUpdate;
        }
    }

    /**
     * @description Updates account record with security validation
     * @param accountRecord Account record to update
     */
    private static void updateAccountRecord(Account accountRecord) {
        if (accountRecord != null) {
            if (!Schema.sObjectType.Account.isAccessible() && !Schema.sObjectType.Account.isUpdateable()) {
                throw new SecurityException('Insufficient permissions to access Account records');
            }
            update accountRecord;
        }
    }
}
