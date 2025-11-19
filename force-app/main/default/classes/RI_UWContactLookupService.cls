/**
 * @description Service class for UW Contact Lookup data operations
 * Contains data fetching and DML operations
 * @author Ranjan Koirala
 * @date 2025-11-12
 */
public without sharing class RI_UWContactLookupService {
    /**
     * @description Fetch Policy record for UW Contact creation
     * @param policyId The Policy record Id
     * @return Policy record
     */
    public static VRNA__Policy__c fetchPolicyForUWContact(Id policyId) {
        RI_UWContactLookupHelper.validatePolicyAccessPermission();
        return [
            SELECT Id, VRNA__Billing_Company__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
    }

    /**
     * @description Fetch Policy record with related details
     * @param policyId The Policy record Id
     * @return Policy record with related fields
     */
    public static VRNA__Policy__c fetchPolicyWithDetails(Id policyId) {
        RI_UWContactLookupHelper.validatePolicyAccessPermission();
        return [
            SELECT Id, VRNA__Billing_Company__c, VRNA__Billing_Company__r.Name, UW_Contact__c, UW_Contact__r.Name
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
    }

    /**
     * @description Fetch Contacts by Account Id
     * @param billingCompanyId The Billing Company Account Id
     * @return List of Contacts
     */
    public static List<Contact> fetchContactsByAccount(Id billingCompanyId) {
        RI_UWContactLookupHelper.validateContactAccessPermission();
        return [
            SELECT Id, Name, Email, Phone, Title
            FROM Contact
            WHERE AccountId = :billingCompanyId
            WITH SECURITY_ENFORCED
            ORDER BY Name
            LIMIT 100
        ];
    }

    /**
     * @description Insert Contact record
     * @param newContact The Contact record to insert
     * @return Id of the inserted Contact
     */
    public static Id insertContact(Contact newContact) {
        RI_UWContactLookupHelper.validateContactCreatePermission();
        Database.insert(newContact, AccessLevel.USER_MODE);
        return newContact.Id;
    }

    /**
     * @description Update Policy with UW Contact and optionally Billing Company
     * @param policy The Policy record to update
     * @param contactId The Contact Id to set as UW Contact
     * @param billingCompanyId The Billing Company Account Id (can be null)
     */
    public static void updatePolicyWithUWContact(VRNA__Policy__c policy, Id contactId, Id billingCompanyId) {
        RI_UWContactLookupHelper.validatePolicyUpdatePermission();
        policy.UW_Contact__c = contactId;
        updateBillingCompanyIfNeeded(policy, billingCompanyId);
        Database.update(policy, AccessLevel.USER_MODE);
    }

    /**
     * @description Update Policy with selected UW Contact
     * @param policyId The Policy record Id
     * @param contactId The Contact Id to set as UW Contact
     */
    public static void updateUWContactOnPolicy(Id policyId, Id contactId) {
        RI_UWContactLookupHelper.validatePolicyUpdatePermission();
        VRNA__Policy__c policy = new VRNA__Policy__c(Id = policyId, UW_Contact__c = contactId);
        Database.update(policy, AccessLevel.USER_MODE);
    }

    /**
     * @description Save both Billing Company and UW Contact to Policy in one transaction
     * @param policyId The Policy record Id
     * @param billingCompanyId The Billing Company Id to save
     * @param contactId The Contact Id to set as UW Contact
     */
    public static void saveBillingCompanyAndUWContact(Id policyId, Id billingCompanyId, Id contactId) {
        RI_UWContactLookupHelper.validatePolicyUpdatePermission();

        VRNA__Policy__c policy = new VRNA__Policy__c(Id = policyId, VRNA__Billing_Company__c = billingCompanyId);

        // Add UW Contact if provided
        if (contactId != null) {
            policy.UW_Contact__c = contactId;
        }

        // Update with user mode to respect field-level security
        Database.update(policy, AccessLevel.USER_MODE);
    }

    /**
     * @description Update Billing Company on Policy if provided and different
     * @param policy The Policy record
     * @param billingCompanyId The Billing Company Account Id (can be null)
     */
    private static void updateBillingCompanyIfNeeded(VRNA__Policy__c policy, Id billingCompanyId) {
        if (billingCompanyId != null && policy.VRNA__Billing_Company__c != billingCompanyId) {
            policy.VRNA__Billing_Company__c = billingCompanyId;
        }
    }
}
