/**
 * @description Helper class for UW Contact Lookup operations to reduce cyclomatic complexity
 * Contains permission validation and data transformation methods
 * @author Ranjan Koirala
 * @date 2025-11-12
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_UWContactLookupHelper {
    /**
     * @description Validate permissions required for creating UW Contact
     * @throws AuraHandledException if permissions are missing
     */
    public static void validateCreateUWContactPermissions() {
        validatePolicyAccessPermission();
        validatePolicyUpdatePermission();
        validateContactCreatePermission();
    }

    /**
     * @description Validate Policy read permission
     * @throws AuraHandledException if permission is missing
     */
    public static void validatePolicyAccessPermission() {
        validateObjectPermission(
            Schema.sObjectType.VRNA__Policy__c.isAccessible(),
            'You do not have access to Policy records.'
        );
    }

    /**
     * @description Validate Policy update permission
     * @throws AuraHandledException if permission is missing
     */
    public static void validatePolicyUpdatePermission() {
        validateObjectPermission(
            Schema.sObjectType.VRNA__Policy__c.isUpdateable(),
            'You do not have permission to update Policy records.'
        );
    }

    /**
     * @description Validate Contact read permission
     * @throws AuraHandledException if permission is missing
     */
    public static void validateContactAccessPermission() {
        validateObjectPermission(
            Schema.sObjectType.Contact.isAccessible(),
            'You do not have access to Contact records.'
        );
    }

    /**
     * @description Validate Contact create permission
     * @throws AuraHandledException if permission is missing
     */
    public static void validateContactCreatePermission() {
        validateObjectPermission(
            Schema.sObjectType.Contact.isCreateable(),
            'You do not have permission to create Contact records.'
        );
    }

    /**
     * @description Generic method to validate object permission
     * @param hasPermission Boolean indicating if permission exists
     * @param errorMessage Error message to throw if permission is missing
     * @throws AuraHandledException if permission is missing
     */
    private static void validateObjectPermission(Boolean hasPermission, String errorMessage) {
        if (!hasPermission) {
            throw new AuraHandledException(errorMessage);
        }
    }

    /**
     * @description Resolve Account Id from parameter or Policy
     * @param billingCompanyId The Billing Company Account Id (can be null)
     * @param policy The Policy record
     * @return Account Id
     * @throws AuraHandledException if Account Id cannot be resolved
     */
    public static Id resolveAccountId(Id billingCompanyId, VRNA__Policy__c policy) {
        if (billingCompanyId != null) {
            return billingCompanyId;
        }
        Id accountId = policy.VRNA__Billing_Company__c;
        if (accountId == null) {
            throw new AuraHandledException('Billing Company must be provided.');
        }
        return accountId;
    }

    /**
     * @description Create Contact record with provided details
     * @param accountId The Account Id to link the Contact
     * @param firstName Contact first name
     * @param lastName Contact last name
     * @param email Contact email
     * @param phone Contact phone
     * @return Contact record (not yet inserted)
     */
    public static Contact createContactRecord(
        Id accountId,
        String firstName,
        String lastName,
        String email,
        String phone
    ) {
        Id contactRecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName()
            .get('Business')
            .getRecordTypeId();

        Contact newContact = new Contact();
        newContact.FirstName = firstName;
        newContact.LastName = lastName;
        newContact.Email = email;
        newContact.Phone = phone;
        newContact.AccountId = accountId;
        newContact.RecordTypeId = contactRecordTypeId;
        newContact.Title = 'Underwriter';
        return newContact;
    }

    /**
     * @description Build policy details map from Policy record
     * @param policy The Policy record
     * @return Map containing policy details
     */
    public static Map<String, Object> buildPolicyDetailsMap(VRNA__Policy__c policy) {
        return new Map<String, Object>{
            'billingCompanyId' => policy.VRNA__Billing_Company__c,
            'billingCompanyName' => getBillingCompanyName(policy),
            'uwContactId' => policy.UW_Contact__c,
            'uwContactName' => getUWContactName(policy)
        };
    }

    /**
     * @description Get Billing Company name from Policy relationship
     * @param policy The Policy record
     * @return Billing Company name or null
     */
    private static String getBillingCompanyName(VRNA__Policy__c policy) {
        return getRelationshipName(policy.VRNA__Billing_Company__r);
    }

    /**
     * @description Get UW Contact name from Policy relationship
     * @param policy The Policy record
     * @return UW Contact name or null
     */
    private static String getUWContactName(VRNA__Policy__c policy) {
        return getRelationshipName(policy.UW_Contact__r);
    }

    /**
     * @description Generic method to extract name from relationship object
     * @param relatedRecord The related SObject record
     * @return Name field value or null if record is null
     */
    private static String getRelationshipName(SObject relatedRecord) {
        return relatedRecord != null ? (String) relatedRecord.get('Name') : null;
    }

    /**
     * @description Build ContactOption list from Contact records
     * @param contacts List of Contact records
     * @return List of ContactOption
     */
    public static List<RI_UWContactLookupController.ContactOption> buildContactOptions(List<Contact> contacts) {
        List<RI_UWContactLookupController.ContactOption> options = new List<RI_UWContactLookupController.ContactOption>();
        for (Contact c : contacts) {
            options.add(new RI_UWContactLookupController.ContactOption(c.Id, c.Name, c.Email, c.Phone, c.Title));
        }
        return options;
    }
}
