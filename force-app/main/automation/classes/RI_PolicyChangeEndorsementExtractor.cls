/**
 * @description Extracts display fields from VRNA__Change_Request_Endorsement__c for the
 *              "Records Matching Condition" modal. Type, Account, and Expiration come from
 *              the endorsement and its related Policy.
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_PolicyChangeEndorsementExtractor {
    /**
     * @description Extracts additional fields from Change Request Endorsement for modal display.
     *              Expects record with VRNA__Policy__r (and optionally VRNA__Policy__r.VRNA__Account__r) populated.
     * @param record The VRNA__Change_Request_Endorsement__c record
     * @return Map<String, Object> Map of additional fields (Type, AccountName, AccountId, AccountUrl, ExpirationDate)
     */
    public static Map<String, Object> extractEndorsementFields(sObject record) {
        Map<String, Object> fields = new Map<String, Object>();

        try {
            // Type from endorsement
            Object typeVal = record.get('VRNA__Type__c');
            fields.put('Type', typeVal != null ? String.valueOf(typeVal) : null);

            // Policy, Account, and Expiration from related Policy
            SObject policyRef = record.getSObject('VRNA__Policy__r');
            if (policyRef != null) {
                fields.put('PolicyName', policyRef.get('Name'));
                Object policyId = record.get('VRNA__Policy__c');
                if (policyId != null) {
                    String policyIdStr = String.valueOf(policyId);
                    fields.put('PolicyId', policyIdStr);
                    fields.put('PolicyUrl', '/lightning/r/VRNA__Policy__c/' + policyIdStr + '/view');
                }
                Object expVal = policyRef.get('VRNA__Expiration_Date__c');
                fields.put('ExpirationDate', expVal);

                SObject accountRef = policyRef.getSObject('VRNA__Account__r');
                if (accountRef != null) {
                    fields.put('AccountName', accountRef.get('Name'));
                    Object accountId = policyRef.get('VRNA__Account__c');
                    if (accountId != null) {
                        String accountIdStr = String.valueOf(accountId);
                        fields.put('AccountId', accountIdStr);
                        fields.put('AccountUrl', '/lightning/r/Account/' + accountIdStr + '/view');
                    }
                }
            }
        } catch (Exception e) {
            Logger.error('Error extracting policy change endorsement fields: ' + e.getMessage(), e);
        }

        return fields;
    }
}
