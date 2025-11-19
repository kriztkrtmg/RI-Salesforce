/**
 * @description Controller for Agency Code lookup component
 * @author Renegade
 * @date 2025-10-14
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_AgencyCodeLookupController {
    /**
     * @description Wrapper class for Agency Code options
     */
    public class AgencyCodeOption {
        /** @description Unique identifier for the option */
        @AuraEnabled
        public String id { get; set; }

        /** @description Agency code value */
        @AuraEnabled
        public String code { get; set; }

        /** @description Display label for the option */
        @AuraEnabled
        public String label { get; set; }

        /** @description Source of the code - 'Appointment' or 'Carrier Code' */
        @AuraEnabled
        public String source { get; set; }

        /** @description State associated with the code */
        @AuraEnabled
        public String state { get; set; }

        /** @description Name of the carrier */
        @AuraEnabled
        public String carrierName { get; set; }

        /**
         * @description Constructor for AgencyCodeOption
         * @param id Record Id
         * @param code Agency code value
         * @param label Display label
         * @param source Source type
         * @param state State value
         * @param carrierName Carrier name
         */
        public AgencyCodeOption(String id, String code, String label, String source, String state, String carrierName) {
            this.id = id;
            this.code = code;
            this.label = label;
            this.source = source;
            this.state = state;
            this.carrierName = carrierName;
        }
    }

    /**
     * @description Wrapper class for Carrier options
     */
    public class CarrierOption {
        /** @description Carrier record Id */
        @AuraEnabled
        public String id { get; set; }

        /** @description Carrier name */
        @AuraEnabled
        public String name { get; set; }

        /** @description Display label */
        @AuraEnabled
        public String label { get; set; }

        /**
         * @description Constructor for CarrierOption
         * @param id Carrier Id
         * @param name Carrier name
         * @param label Display label
         */
        public CarrierOption(String id, String name, String label) {
            this.id = id;
            this.name = name;
            this.label = label;
        }
    }

    /**
     * @description Get agency code options based on policy information
     * @param policyId The Policy record Id
     * @return List of agency code options
     */
    @AuraEnabled(cacheable=false)
    public static List<AgencyCodeOption> getAgencyCodeOptions(Id policyId) {
        try {
            // Validate permissions
            RI_PolicyService.validateReadPermissions();

            // Get Policy details
            VRNA__Policy__c policy = RI_PolicyService.queryPolicyRecord(policyId);

            // Determine which method to use based on policy settings
            return getOptionsBasedOnPolicyType(policy);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching agency codes: ' + e.getMessage());
        }
    }

    /**
     * @description Get options based on policy type (House vs Non-House)
     * @param policy The Policy record
     * @return List of agency code options
     */
    private static List<AgencyCodeOption> getOptionsBasedOnPolicyType(VRNA__Policy__c policy) {
        // If House is checked, get codes from Carrier Code object
        if (policy.VRNA__House__c == true) {
            return RI_AgencyCodeCarrierService.getCarrierCodeOptions(policy);
        }

        // Otherwise, get codes from Appointments
        if (policy.VRNA__Primary_Producer__c != null && policy.VRNA__Billing_Company__c != null) {
            return RI_AgencyCodeAppointmentService.getAppointmentCodeOptions(policy);
        }

        return new List<AgencyCodeOption>();
    }

    /**
     * @description Save agency code to Policy
     * @param policyId The Policy record Id
     * @param agencyCode The agency code to save
     */
    @AuraEnabled
    public static void saveAgencyCode(Id policyId, String agencyCode) {
        try {
            RI_PolicyService.validatePolicyUpdatePermission();

            VRNA__Policy__c policy = new VRNA__Policy__c(Id = policyId, VRNA__Agency_Code__c = agencyCode);

            // Update with user mode to respect field-level security
            Database.update(policy, AccessLevel.USER_MODE);
        } catch (Exception e) {
            throw new AuraHandledException('Error saving agency code: ' + e.getMessage());
        }
    }

    /**
     * @description Get available carriers for selection based on policy context
     * @param policyId The Policy record Id
     * @return List of carrier options
     */
    @AuraEnabled(cacheable=false)
    public static List<CarrierOption> getAvailableCarriers(Id policyId) {
        try {
            return RI_BillingCompanyService.getAvailableCarriers(policyId);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching carriers: ' + e.getMessage());
        }
    }

    /**
     * @description Get agency codes for a specific carrier without saving
     * @param policyId The Policy record Id
     * @param billingCompanyId The Billing Company Id to preview codes for
     * @return List of agency code options
     */
    @AuraEnabled(cacheable=false)
    public static List<AgencyCodeOption> getAgencyCodesForCarrier(Id policyId, Id billingCompanyId) {
        try {
            return RI_BillingCompanyService.getAgencyCodesForCarrier(policyId, billingCompanyId);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching agency codes: ' + e.getMessage());
        }
    }

    /**
     * @description Save both Billing Company and Agency Code to Policy
     * @param policyId The Policy record Id
     * @param billingCompanyId The Billing Company Id to save
     * @param agencyCode The agency code to save
     */
    @AuraEnabled
    public static void saveBillingCompanyAndAgencyCode(Id policyId, Id billingCompanyId, String agencyCode) {
        try {
            RI_BillingCompanyService.saveBillingCompanyAndAgencyCode(policyId, billingCompanyId, agencyCode);
        } catch (Exception e) {
            throw new AuraHandledException('Error saving billing company and agency code: ' + e.getMessage());
        }
    }

    /**
     * @description Save Billing Company, Agency Code, and UW Contact to Policy in one transaction
     * @param policyId The Policy record Id
     * @param billingCompanyId The Billing Company Id to save
     * @param agencyCode The agency code to save (can be null)
     * @param uwContactId The UW Contact Id to save (can be null)
     */
    @AuraEnabled
    public static void saveBillingCompanyAgencyCodeAndUWContact(
        Id policyId,
        Id billingCompanyId,
        String agencyCode,
        Id uwContactId
    ) {
        try {
            RI_BillingCompanyService.saveBillingCompanyAgencyCodeAndUWContact(
                policyId,
                billingCompanyId,
                agencyCode,
                uwContactId
            );
        } catch (Exception e) {
            throw new AuraHandledException(
                'Error saving billing company, agency code, and UW contact: ' + e.getMessage()
            );
        }
    }

    /**
     * @description Get current policy details for component initialization
     * @param policyId The Policy record Id
     * @return Map containing policy details
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getPolicyDetails(Id policyId) {
        try {
            return RI_PolicyService.getPolicyDetails(policyId);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching policy details: ' + e.getMessage());
        }
    }
}
