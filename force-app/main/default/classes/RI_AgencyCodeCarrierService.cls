/**
 * @description Service class for fetching agency codes from Carrier Code records
 * @author Prakash Kafle
 * @date 2025-10-16
 */
public without sharing class RI_AgencyCodeCarrierService {
    
    /**
     * @description Get agency codes from Carrier Code object based on Agency and Billing Carrier
     * @param policy The Policy record with required fields populated
     * @return List of agency code options from carrier codes
     */
    public static List<RI_AgencyCodeLookupController.AgencyCodeOption> getCarrierCodeOptions(VRNA__Policy__c policy) {
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = new List<RI_AgencyCodeLookupController.AgencyCodeOption>();
        
        if (policy.VRNA__Billing_Company__c == null) {
            return options;
        }
        
        try {
            Id agencyId = getAgencyId(policy);
            if (agencyId == null) {
                return options;
            }
            
            List<Carrier_Code__c> carrierCodes = queryCarrierCodes(
                agencyId, 
                policy.VRNA__Billing_Company__c, 
                policy.VRNA__Policy_Issuing_State_picklist__c
            );
            
            options = buildCarrierCodeOptions(carrierCodes);
            
        } catch (Exception e) {
            // Re-throw with more context
            throw new AuraHandledException('Error fetching carrier codes: ' + e.getMessage());
        }
        
        return options;
    }
    
    /**
     * @description Find Agency__c record based on Branch or Agency field
     * @param policy The Policy record
     * @return Agency Id or null if not found
     */
    private static Id getAgencyId(VRNA__Policy__c policy) {
        List<Agency__c> agencies = new List<Agency__c>();
        
        // First try to find by Branch
        if (String.isNotBlank(policy.VRNA__Branch__c)) {
            agencies = queryAgencyByBranch(policy.VRNA__Branch__c);
        }
        
        // If no agency found by branch, try by Agency name
        if (agencies.isEmpty() && String.isNotBlank(policy.VRNA__Agency__c)) {
            agencies = queryAgencyByName(policy.VRNA__Agency__c);
        }
        
        return agencies.isEmpty() ? null : agencies[0].Id;
    }
    
    /**
     * @description Query Agency by Branch name
     * @param branchName The branch name
     * @return List of Agency records
     */
    private static List<Agency__c> queryAgencyByBranch(String branchName) {
        return [
            SELECT Id, Name, Agency_Type__c
            FROM Agency__c
            WHERE Name = :branchName
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
    }
    
    /**
     * @description Query Agency by Agency name
     * @param agencyName The agency name
     * @return List of Agency records
     */
    private static List<Agency__c> queryAgencyByName(String agencyName) {
        return [
            SELECT Id, Name, Agency_Type__c
            FROM Agency__c
            WHERE Name = :agencyName
            OR Agency_Type__c = :agencyName
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
    }
    
    /**
     * @description Query carrier codes for the given criteria
     * @param agencyId The agency Id
     * @param billingCarrierId The billing carrier Id
     * @param policyState The policy state (optional)
     * @return List of Carrier_Code__c records
     */
    private static List<Carrier_Code__c> queryCarrierCodes(Id agencyId, Id billingCarrierId, String policyState) {
        List<Carrier_Code__c> carrierCodes = new List<Carrier_Code__c>();
        
        if (String.isNotBlank(policyState)) {
            // Query with state filter
            carrierCodes = [
                SELECT Id, Name, State__c, Agency_code__r.Name, Carrier__r.Name, Code_Type__c, Carrier__c
                FROM Carrier_Code__c
                WHERE Agency_code__c = :agencyId
                AND Carrier__c = :billingCarrierId
                AND (State__c = null OR State__c INCLUDES (:policyState))
                WITH SECURITY_ENFORCED
            ];
        } else {
            // Query without state filter
            carrierCodes = [
                SELECT Id, Name, State__c, Agency_code__r.Name, Carrier__r.Name, Code_Type__c, Carrier__c
                FROM Carrier_Code__c
                WHERE Agency_code__c = :agencyId
                AND Carrier__c = :billingCarrierId
                WITH SECURITY_ENFORCED
            ];
        }
        
        return carrierCodes;
    }
    
    /**
     * @description Build agency code options from carrier code records
     * @param carrierCodes List of Carrier_Code__c records
     * @return List of AgencyCodeOption instances
     */
    private static List<RI_AgencyCodeLookupController.AgencyCodeOption> buildCarrierCodeOptions(List<Carrier_Code__c> carrierCodes) {
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = new List<RI_AgencyCodeLookupController.AgencyCodeOption>();
        
        for (Carrier_Code__c cc : carrierCodes) {
            String label = buildCarrierCodeLabel(cc);
            
            options.add(new RI_AgencyCodeLookupController.AgencyCodeOption(
                cc.Id,
                cc.Name,
                label,
                'Carrier Code',
                cc.State__c,
                cc.Carrier__r.Name
            ));
        }
        
        return options;
    }
    
    /**
     * @description Build label for carrier code option
     * @param carrierCode The Carrier_Code__c record
     * @return Formatted label string
     */
    private static String buildCarrierCodeLabel(Carrier_Code__c carrierCode) {
        String label = carrierCode.Name;
        
        if (String.isNotBlank(carrierCode.Carrier__r.Name)) {
            label += ' - ' + carrierCode.Carrier__r.Name;
        }
        
        if (String.isNotBlank(carrierCode.Code_Type__c)) {
            label += ' (' + carrierCode.Code_Type__c + ')';
        }
        
        return label;
    }
}

