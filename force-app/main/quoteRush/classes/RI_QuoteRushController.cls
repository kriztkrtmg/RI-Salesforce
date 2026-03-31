/**
 * @description Controller class for Quote Rush functionality, providing methods to integrate with external Quote Rush API
 * and synchronize lead information with Salesforce records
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
            Logger.saveLog();
            RI_ExceptionUtils.throwAuraHandledException(e.getMessage());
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
            RI_SFObjectDTO.DataContainer processedData = RI_QuoteRushMapper.processor(leadInfo, params);
            Map<String, Object> salesforceRecords = RI_SFObjectDtoFieldMapper.processor(processedData);

            VRNA__Policy__c policyRecord = null;
            Property__c propertyRecord = null;
            Account accountRecord = null;
            VRNA__PL_Coverage_Options__c plCoverageRecord = null;
            List<Proposed_Carrier__c> proposedCarrierRecords = null;

            // Optimized loop with switch statement for better performance
            for (String objectType : salesforceRecords.keySet()) {
                if (!RI_QuoteRushHelper.hasObjectAccess(objectType)) {
                    Logger.info('User does not have access to object: ' + objectType);
                    continue;
                }

                Object recordData = salesforceRecords.get(objectType);

                switch on objectType {
                    when 'VRNA__Policy__c' {
                        policyRecord = (VRNA__Policy__c) recordData;
                        policyRecord.Id = params.policyId;
                    }
                    when 'Account' {
                        accountRecord = (Account) recordData;
                        accountRecord.Id = params.accountId;
                    }
                    when 'VRNA__PL_Coverage_Options__c' {
                        plCoverageRecord = (VRNA__PL_Coverage_Options__c) recordData;
                        plCoverageRecord.VRNA__Policy__c = params.policyId;
                    }
                    when 'Property__c' {
                        propertyRecord = (Property__c) recordData;
                        propertyRecord.Account__c = params.accountId;
                    }
                    when 'Proposed_Carrier__c' {
                        proposedCarrierRecords = (List<Proposed_Carrier__c>) recordData;
                    }
                }
            }

            updatePolicyRecord(policyRecord);
            updateAccountRecord(accountRecord);
            RI_QuoteRushProposedCarrier.deleteAndCreateProposedCarriers(proposedCarrierRecords, params);
            RI_QuoteRushPLCoverage.createOrUpdate(plCoverageRecord, params.policyId);
            RI_QuoteRushPropertyAsset.createOrUpdate(propertyRecord, params);
            Logger.saveLog();
            return true;
        } catch (Exception e) {
            Logger.error('Error in syncQuoteRushLeadInfo method: ' + e.getMessage());
            Logger.saveLog();
            RI_ExceptionUtils.throwAuraHandledException(e.getMessage());
            return false;
        }
    }

    /**
     * @description Updates policy record with security validation
     * @param policyRecord policy record to update
     */
    private static void updatePolicyRecord(VRNA__Policy__c policyRecord) {
        Set<String> validStatuses = new Set<String>{ 'Pre-Qualification', 'Renewal Prep', 'Policy Review' };
        if (policyRecord != null) {
            if (
                !Schema.sObjectType.VRNA__Policy__c.isAccessible() && !Schema.sObjectType.VRNA__Policy__c.isUpdateable()
            ) {
                throw new SecurityException('Insufficient permissions to access Policy records');
            }
            policyRecord.QuoteRush_Synced__c = true;
            String policyStatus = getPolicyStatus(policyRecord.Id);
            if (validStatuses.contains(policyStatus)) {
                policyRecord.VRNA__Status__c = 'Quoting';
            }
            update policyRecord;
        }
    }

    /**
     * @description Retrieves the status of a policy
     * @param policyId The ID of the policy to retrieve the status for
     * @return String The status of the policy
     */
    private static String getPolicyStatus(Id policyId) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Policy records');
        }
        VRNA__Policy__c policy = [SELECT Id, VRNA__Status__c FROM VRNA__Policy__c WHERE Id = :policyId LIMIT 1];
        return policy.VRNA__Status__c;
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
