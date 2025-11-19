/**
 * @description Controller for UW Contact Lookup component
 * @author Ranjan Koirala
 * @date 2025-11-12
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_UWContactLookupController {
    /**
     * @description Create a new Contact linked to Billing Company and set as UW Contact on Policy
     * @param policyId The Policy record Id
     * @param billingCompanyId The Billing Company Account Id (can be null if already on policy)
     * @param firstName Contact first name
     * @param lastName Contact last name
     * @param email Contact email
     * @param phone Contact phone
     * @return Id of the created Contact
     */
    @AuraEnabled
    public static Id createUWContact(
        Id policyId,
        Id billingCompanyId,
        String firstName,
        String lastName,
        String email,
        String phone
    ) {
        try {
            RI_UWContactLookupHelper.validateCreateUWContactPermissions();
            VRNA__Policy__c policy = RI_UWContactLookupService.fetchPolicyForUWContact(policyId);
            Id accountId = RI_UWContactLookupHelper.resolveAccountId(billingCompanyId, policy);
            Contact newContact = RI_UWContactLookupHelper.createContactRecord(
                accountId,
                firstName,
                lastName,
                email,
                phone
            );
            RI_UWContactLookupService.insertContact(newContact);
            RI_UWContactLookupService.updatePolicyWithUWContact(policy, newContact.Id, billingCompanyId);
            return newContact.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating UW Contact: ' + e.getMessage());
        }
    }

    /**
     * @description Update Policy with selected UW Contact
     * @param policyId The Policy record Id
     * @param contactId The Contact Id to set as UW Contact
     */
    @AuraEnabled
    public static void updateUWContact(Id policyId, Id contactId) {
        try {
            RI_UWContactLookupService.updateUWContactOnPolicy(policyId, contactId);
        } catch (Exception e) {
            throw new AuraHandledException('Error updating UW Contact: ' + e.getMessage());
        }
    }

    /**
     * @description Save both Billing Company and UW Contact to Policy in one transaction
     * @param policyId The Policy record Id
     * @param billingCompanyId The Billing Company Id to save
     * @param contactId The Contact Id to set as UW Contact
     */
    @AuraEnabled
    public static void saveBillingCompanyAndUWContact(Id policyId, Id billingCompanyId, Id contactId) {
        try {
            RI_UWContactLookupService.saveBillingCompanyAndUWContact(policyId, billingCompanyId, contactId);
        } catch (Exception e) {
            throw new AuraHandledException('Error saving Billing Company and UW Contact: ' + e.getMessage());
        }
    }

    /**
     * @description Get Policy details including Billing Company
     * @param policyId The Policy record Id
     * @return Map containing policy details
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getPolicyDetails(Id policyId) {
        try {
            VRNA__Policy__c policy = RI_UWContactLookupService.fetchPolicyWithDetails(policyId);
            return RI_UWContactLookupHelper.buildPolicyDetailsMap(policy);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching policy details: ' + e.getMessage());
        }
    }

    /**
     * @description Get existing Contacts for the Billing Company (matching lookup filter)
     * @param billingCompanyId The Billing Company Account Id
     * @return List of Contact options
     */
    @AuraEnabled(cacheable=false)
    public static List<ContactOption> getUWContacts(Id billingCompanyId) {
        try {
            if (billingCompanyId == null) {
                return new List<ContactOption>();
            }
            List<Contact> contacts = RI_UWContactLookupService.fetchContactsByAccount(billingCompanyId);
            return RI_UWContactLookupHelper.buildContactOptions(contacts);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching contacts: ' + e.getMessage());
        }
    }

    /**
     * @description Get available Billing Companies for selection
     * @param policyId The Policy record Id
     * @return List of CarrierOption (reusing from AgencyCodeLookupController pattern)
     */
    @AuraEnabled(cacheable=false)
    public static List<RI_AgencyCodeLookupController.CarrierOption> getAvailableBillingCompanies(Id policyId) {
        try {
            return RI_BillingCompanyService.getAvailableCarriers(policyId);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching billing companies: ' + e.getMessage());
        }
    }

    /**
     * @description Wrapper class for Contact options
     */
    public class ContactOption {
        /** @description Contact Id */
        @AuraEnabled
        public String id { get; set; }
        /** @description Contact Name */
        @AuraEnabled
        public String name { get; set; }
        /** @description Contact Email */
        @AuraEnabled
        public String email { get; set; }
        /** @description Contact Phone */
        @AuraEnabled
        public String phone { get; set; }
        /** @description Contact Title */
        @AuraEnabled
        public String title { get; set; }

        /**
         * @description Constructor for ContactOption
         * @param id Contact Id
         * @param name Contact Name
         * @param email Contact Email
         * @param phone Contact Phone
         * @param title Contact Title
         */
        public ContactOption(Id id, String name, String email, String phone, String title) {
            this.id = id;
            this.name = name;
            this.email = email;
            this.phone = phone;
            this.title = title;
        }
    }
}
