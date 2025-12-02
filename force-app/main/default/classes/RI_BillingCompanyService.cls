/**
 * @description Service class for Billing Company operations
 * @author Renegade
 * @date 2025-10-17
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_BillingCompanyService {
    /**
     * @description Get available carriers for selection based on policy context
     * @param policyId The Policy record Id
     * @return List of carrier options
     */
    public static List<RI_AgencyCodeLookupController.CarrierOption> getAvailableCarriers(Id policyId) {
        RI_PolicyService.validateReadPermissions();
        // For both House and Non-House accounts, return all active carriers
        return getAllActiveCarriers();
    }

    /**
     * @description Get agency codes for a specific carrier without saving
     * @param policyId The Policy record Id
     * @param billingCompanyId The Billing Company Id to preview codes for
     * @return List of agency code options
     */
    public static List<RI_AgencyCodeLookupController.AgencyCodeOption> getAgencyCodesForCarrier(
        Id policyId,
        Id billingCompanyId
    ) {
        VRNA__Policy__c policy = RI_PolicyService.queryPolicyRecord(policyId);

        // Create temporary policy with selected billing company (for preview only)
        VRNA__Policy__c tempPolicy = policy.clone(false, true);
        tempPolicy.VRNA__Billing_Company__c = billingCompanyId;

        // Get options based on policy type
        if (tempPolicy.VRNA__House__c == true) {
            return RI_AgencyCodeCarrierService.getCarrierCodeOptions(tempPolicy);
        } else if (tempPolicy.VRNA__Primary_Producer__c != null && billingCompanyId != null) {
            return RI_AgencyCodeAppointmentService.getAppointmentCodeOptions(tempPolicy);
        }

        return new List<RI_AgencyCodeLookupController.AgencyCodeOption>();
    }

    /**
     * @description Save both Billing Company and Agency Code to Policy in one transaction
     * @param policyId The Policy record Id
     * @param billingCompanyId The Billing Company Id to save
     * @param agencyCode The agency code to save
     */
    public static void saveBillingCompanyAndAgencyCode(Id policyId, Id billingCompanyId, String agencyCode) {
        saveBillingCompanyAgencyCodeAndUWContact(policyId, billingCompanyId, agencyCode, null, null);
    }

    /**
     * @description Save Billing Company, Agency Code, UW Contact, and Billed via Broker to Policy in one transaction
     * @param policyId The Policy record Id
     * @param billingCompanyId The Billing Company Id to save
     * @param agencyCode The agency code to save (can be null to clear)
     * @param uwContactId The UW Contact Id to save (can be null to clear)
     * @param billedViaBroker The Billed via Broker value to save (can be null)
     */
    public static void saveBillingCompanyAgencyCodeAndUWContact(
        Id policyId,
        Id billingCompanyId,
        String agencyCode,
        Id uwContactId,
        Boolean billedViaBroker
    ) {
        RI_PolicyService.validatePolicyUpdatePermission();

        VRNA__Policy__c policy = new VRNA__Policy__c(Id = policyId, VRNA__Billing_Company__c = billingCompanyId);

        // Handle agency code - set if provided, clear if explicitly null (when agencyCode is empty string or null and we want to clear)
        if (String.isNotBlank(agencyCode)) {
            policy.VRNA__Agency_Code__c = agencyCode;
        } else {
            // Clear agency code if it's blank/null
            policy.VRNA__Agency_Code__c = null;
        }

        // Handle UW Contact - always set (either to the new value or null to clear)
        policy.UW_Contact__c = uwContactId;

        // Handle Billed via Broker - only set if a value is provided (not null)
        // Checkbox fields cannot be set to null, so we only update when a boolean value is provided
        if (billedViaBroker != null) {
            policy.Billed_Via_Broker__c = billedViaBroker;
        }

        // Update with user mode to respect field-level security
        Database.update(policy, AccessLevel.USER_MODE);
    }

    /**
     * @description Get all active carriers (for House accounts)
     * @return List of carrier options
     */
    private static List<RI_AgencyCodeLookupController.CarrierOption> getAllActiveCarriers() {
        List<Account> carriers = [
            SELECT Id, Name
            FROM Account
            WHERE
                RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
                AND (VRNA__Billing_Company__c = TRUE
                OR VRNA__MGA_Broker_Checkbox__c = TRUE)
            WITH SECURITY_ENFORCED
            ORDER BY Name
        ];

        List<RI_AgencyCodeLookupController.CarrierOption> options = new List<RI_AgencyCodeLookupController.CarrierOption>();
        for (Account carrier : carriers) {
            options.add(new RI_AgencyCodeLookupController.CarrierOption(carrier.Id, carrier.Name, carrier.Name));
        }

        return options;
    }
}
