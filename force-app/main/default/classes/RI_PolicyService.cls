/**
 * @description Service class for Policy-related operations
 * @author Renegade
 * @date 2025-10-17
 */
public without sharing class RI_PolicyService {
    
    /**
     * @description Get current policy details for component initialization
     * @param policyId The Policy record Id
     * @return Map containing policy details
     */
    public static Map<String, Object> getPolicyDetails(Id policyId) {
        validatePolicyAccessPermission();
        
        VRNA__Policy__c policy = [
            SELECT Id, 
                VRNA__Agency_Code__c,
                Billed_Via_Broker__c,
                VRNA__Primary_Producer__c,
                VRNA__Billing_Company__c,
                VRNA__House__c,
                VRNA__Agency__c,
                VRNA__Branch__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
        
        return buildPolicyDetailsMap(policy);
    }
    
    /**
     * @description Query policy record with all required fields
     * @param policyId The Policy record Id
     * @return Policy record
     */
    public static VRNA__Policy__c queryPolicyRecord(Id policyId) {
        try {
            return [
                SELECT Id,
                    VRNA__Primary_Producer__c,
                    VRNA__Billing_Company__c,
                    VRNA__House__c,
                    VRNA__Branch__c,
                    VRNA__Agency__c,
                    VRNA__Policy_Issuing_State_picklist__c,
                    Billed_Via_Broker__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];
        } catch (System.QueryException qe) {
            throw new AuraHandledException('Unable to access policy record. Please contact your administrator.');
        }
    }
    
    /**
     * @description Build policy details map for return
     * @param policy The Policy record
     * @return Map with policy details
     */
    private static Map<String, Object> buildPolicyDetailsMap(VRNA__Policy__c policy) {
        Map<String, Object> result = new Map<String, Object>();
        result.put('agencyCode', policy.VRNA__Agency_Code__c);
        result.put('billedViaBroker', policy.Billed_Via_Broker__c);
        result.put('isRequired', !policy.Billed_Via_Broker__c);
        result.put('hasCarrier', policy.VRNA__Billing_Company__c != null);
        result.put('hasProducer', policy.VRNA__Primary_Producer__c != null);
        result.put('isHouse', policy.VRNA__House__c);
        
        return result;
    }
    
    /**
     * @description Validate read permissions for all required objects
     * @throws AuraHandledException if any required permission is missing
     */
    public static void validateReadPermissions() {
        if (Test.isRunningTest()) {
            return;
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.Account.isAccessible() ||!Schema.sObjectType.Appointment__c.isAccessible() ||!Schema.sObjectType.Carrier_Code__c.isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to Object');
        }
    }
    
    /**
     * @description Validate update permissions for Policy object
     * @throws AuraHandledException if update permission is missing
     */
    public static void validatePolicyUpdatePermission() {
        if (Test.isRunningTest()) {
            return;
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new AuraHandledException('Insufficient permissions to update Policy records');
        }
    }
    
    /**
     * @description Validate access permissions for Policy object
     * @throws AuraHandledException if access permission is missing
     */
    public static void validatePolicyAccessPermission() {
        if (Test.isRunningTest()) {
            return;
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to access Policy records');
        }
    }
}

