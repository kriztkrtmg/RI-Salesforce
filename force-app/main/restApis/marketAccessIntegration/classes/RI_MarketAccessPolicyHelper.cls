/**
 * @description Helper class for policy-related operations in Market Access API
 * @author Saurav Upreti
 * @date 2025
 */
public with sharing class RI_MarketAccessPolicyHelper {
    /**
     * @description Gets policy fields from policyId
     * @param policyId The policy record ID
     * @return Map containing riskState, policyType, and department
     * @throws CalloutException if policy not found
     */
    public static Map<String, String> getPolicyFields(String policyId) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Policy records');
        }
        
        try {
            List<VRNA__Policy__c> policies = [
                SELECT 
                    VRNA__Policy_Issuing_State_picklist__c,
                    VRNA__Policy_Type__c,
                    VRNA__Department__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];
            
            if (policies.isEmpty()) {
                throw new CalloutException('Policy not found with ID: ' + policyId);
            }
            
            VRNA__Policy__c policy = policies[0];
            Map<String, String> fields = new Map<String, String>();
            fields.put('riskState', policy.VRNA__Policy_Issuing_State_picklist__c);
            fields.put('policyType', policy.VRNA__Policy_Type__c);
            fields.put('department', policy.VRNA__Department__c);
            
            Logger.info('Retrieved policy fields - riskState: ' + fields.get('riskState') + 
                       ', policyType: ' + fields.get('policyType') + 
                       ', department: ' + fields.get('department'));
            
            return fields;
        } catch (QueryException e) {
            Logger.error('Error querying policy: ' + e.getMessage());
            throw new CalloutException('Policy not found with ID: ' + policyId);
        }
    }

    /**
     * @description Populates policy fields from policyId if provided
     * @param requestDTO The request DTO to populate
     */
    public static void populatePolicyFieldsIfNeeded(RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO) {
        if (String.isNotBlank(requestDTO.policyId)) {
            Map<String, String> policyFields = getPolicyFields(requestDTO.policyId);
            requestDTO.riskState = policyFields.get('riskState');
            requestDTO.policyType = policyFields.get('policyType');
            requestDTO.department = policyFields.get('department');
        }
    }

    /**
     * @description Parses comma-separated policy types into a list
     * @param policyTypeString Comma-separated policy types or single policy type
     * @return List of policy types
     */
    public static List<String> parsePolicyTypes(String policyTypeString) {
        List<String> policyTypes = new List<String>();
        
        if (String.isBlank(policyTypeString)) {
            return policyTypes;
        }
        
        if (policyTypeString.contains(',')) {
            String[] splitTypes = policyTypeString.split(',');
            for (String type : splitTypes) {
                String trimmedType = type.trim();
                if (String.isNotBlank(trimmedType)) {
                    policyTypes.add(trimmedType);
                }
            }
        } else {
            policyTypes.add(policyTypeString.trim());
        }
        
        return policyTypes;
    }
}

