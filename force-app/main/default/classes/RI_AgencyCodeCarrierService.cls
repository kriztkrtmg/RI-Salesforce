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
        if (policy.VRNA__Billing_Company__c == null) {
            return new List<RI_AgencyCodeLookupController.AgencyCodeOption>();
        }
        
        List<Carrier_Code__c> carrierCodes = queryCarrierCodesByBranchAndAgency(policy);
        return buildCarrierCodeOptions(carrierCodes);
    }
    
    /**
     * @description Query carrier codes with fallback logic:
     * Priority 1: Match by Branch (specific branch codes)
     * Priority 2: If no results, match by Agency (master/parent agency codes)
     * @param policy The Policy record with Branch, Agency, Billing Company, and State
     * @return List of Carrier_Code__c records
     */
    private static List<Carrier_Code__c> queryCarrierCodesByBranchAndAgency(VRNA__Policy__c policy) {
        if (String.isBlank(policy.VRNA__Branch__c) && String.isBlank(policy.VRNA__Agency__c)) {
            return new List<Carrier_Code__c>();
        }
 
        // Special handling: Platform branch uses agency-based matching only
        if (String.isNotBlank(policy.VRNA__Branch__c) && policy.VRNA__Branch__c.trim().equalsIgnoreCase('Platform')) {
            return String.isNotBlank(policy.VRNA__Agency__c)
                ? queryByAgencyName(
                    policy.VRNA__Agency__c,
                    policy.VRNA__Billing_Company__c,
                    policy.VRNA__Policy_Issuing_State_picklist__c
                )
                : new List<Carrier_Code__c>();
        }

        // Non-platform branches search strictly by branch name when provided
        if (String.isNotBlank(policy.VRNA__Branch__c)) {
            return queryByAgencyName(
                policy.VRNA__Branch__c,
                policy.VRNA__Billing_Company__c,
                policy.VRNA__Policy_Issuing_State_picklist__c
            );
        }
 
        // Branch not provided and not a Platform policy – no carrier codes available
        return new List<Carrier_Code__c>();
    }
    
    /**
     * @description Query carrier codes by agency name
     * Uses dynamic SOQL with bind variables to prevent injection attacks
     * @param agencyName The agency name to match
     * @param billingCarrierId The billing carrier Id
     * @param policyState The policy state (optional)
     * @return List of Carrier_Code__c records ordered by Name
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    private static List<Carrier_Code__c> queryByAgencyName(
        String agencyName, 
        Id billingCarrierId, 
        String policyState
    ) {
        String query = 
            'SELECT Id, Name, State__c, Agency_code__r.Name, Carrier__r.Name, ' +
            'Code_Type__c, Carrier__c, Associated_Master_Parent_Code__c ' +
            'FROM Carrier_Code__c ' +
            'WHERE Agency_code__r.Name = :agencyName ' +
            'AND Carrier__c = :billingCarrierId ';
        
        if (String.isNotBlank(policyState)) {
            query += 'AND (State__c = null OR State__c INCLUDES (:policyState)) ';
        }
        
        query += 'WITH SECURITY_ENFORCED ORDER BY Name';
        
        return Database.query(query);
    }
    
    /**
     * @description Build agency code options from carrier code records
     * @param carrierCodes List of Carrier_Code__c records
     * @return List of AgencyCodeOption instances
     */
    private static List<RI_AgencyCodeLookupController.AgencyCodeOption> buildCarrierCodeOptions(
        List<Carrier_Code__c> carrierCodes
    ) {
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = 
            new List<RI_AgencyCodeLookupController.AgencyCodeOption>();
        
        for (Carrier_Code__c cc : carrierCodes) {
            String agencyCode = cc.Name;
            
            options.add(new RI_AgencyCodeLookupController.AgencyCodeOption(
                cc.Id,
                agencyCode,
                buildCarrierCodeLabel(cc, agencyCode),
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
     * @param agencyCode The agency code to display
     * @return Formatted label string
     */
    private static String buildCarrierCodeLabel(Carrier_Code__c carrierCode, String agencyCode) {
        List<String> parts = new List<String>{ agencyCode };
        
        if (String.isNotBlank(carrierCode.Carrier__r.Name)) {
            parts.add(carrierCode.Carrier__r.Name);
        }
        if (String.isNotBlank(carrierCode.Code_Type__c)) {
            parts.add('(' + carrierCode.Code_Type__c + ')');
        }
        
        return String.join(parts, ' - ');
    }
}