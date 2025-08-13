/**
 * @description Prefills the application with the policy and account information
 * @param policy The policy record
 * @param answers The answers map
 * @return The prefilled application
 */
public with sharing class RI_BrizaApplicationPrefill {
    /**
     * @description Prefills the application with the policy and account information
     * @param policy The policy record
     * @param answers The answers map
     * @return The prefilled application
     */
    public static Map<String, Object> prefillApplication(VRNA__Policy__c policy, Map<String, Object> answers) {
        Map<String, Object> prefill = new Map<String, Object>(answers);

        addContactData(prefill, policy.VRNA__Account__c);
        addPolicyData(prefill, policy);
        addAccountData(prefill, policy);
        addMailingAddress(prefill, policy);

        return prefill;
    }

    /**
     * @description Adds contact data to the prefill map
     * @param prefill The prefill map to update
     * @param accountId The account ID
     */
    private static void addContactData(Map<String, Object> prefill, String accountId) {
        Contact contact = getContact(accountId);
        if (contact != null) {
            addIfNotBlank(prefill, 'ApplicantFirstName', contact.FirstName);
            addIfNotBlank(prefill, 'ApplicantLastName', contact.LastName);
            addIfNotBlank(prefill, 'EmailAddress', contact.Email);
            addIfNotBlank(prefill, 'PhoneNumber', contact.Phone);
        }
    }

    /**
     * @description Adds policy date information to the prefill map
     * @param prefill The prefill map to update
     * @param policy The policy record
     */
    private static void addPolicyData(Map<String, Object> prefill, VRNA__Policy__c policy) {
        if (policy.VRNA__Effective_Date__c != null) {
            Datetime dateVal = Datetime.newInstance(
                policy.VRNA__Effective_Date__c.year(),
                policy.VRNA__Effective_Date__c.month(),
                policy.VRNA__Effective_Date__c.day()
            );
            prefill.put('PolicyStartDate', dateVal.format('yyyy-MM-dd'));
        }
    }

    /**
     * @description Adds account data to the prefill map
     * @param prefill The prefill map to update
     * @param policy The policy record
     */
    private static void addAccountData(Map<String, Object> prefill, VRNA__Policy__c policy) {
        if (policy.VRNA__Account__r.VRNA__Number_of_Employees__c != null) {
            prefill.put('Location1TotalEmployees', policy.VRNA__Account__r.VRNA__Number_of_Employees__c);
        }
        if (policy.VRNA__Account__r.VRNA__Date_Business_Started__c != null) {
            Datetime dateVal = Datetime.newInstance(
                policy.VRNA__Account__r.VRNA__Date_Business_Started__c.year(),
                policy.VRNA__Account__r.VRNA__Date_Business_Started__c.month(),
                policy.VRNA__Account__r.VRNA__Date_Business_Started__c.day()
            );
            prefill.put('BusinessStartDate', dateVal.format('yyyy-MM-dd'));
        }
    }

    /**
     * @description Adds mailing address to the prefill map
     * @param prefill The prefill map to update
     * @param policy The policy record
     */
    private static void addMailingAddress(Map<String, Object> prefill, VRNA__Policy__c policy) {
        prefill.put(
            'MailingAddress',
            new Map<String, String>{
                'street' => getStringValue(policy.VRNA__Account__r.Risk_Address__Street__s),
                'secondary' => '',
                'city' => getStringValue(policy.VRNA__Account__r.Risk_Address__City__s),
                'region' => getStringValue(policy.VRNA__Account__r.Risk_Address__StateCode__s),
                'postalCode' => getStringValue(policy.VRNA__Account__r.Risk_Address__PostalCode__s),
                'county' => getStringValue(policy.VRNA__Account__r.Mailing_County__c),
                'country' => getStringValue(policy.VRNA__Account__r.Risk_Address__CountryCode__s)
            }
        );
    }

    /**
     * @description Utility method to add a value to the map only if it's not blank
     * @param targetMap The map to update
     * @param key The key to add
     * @param value The value to check and add
     */
    private static void addIfNotBlank(Map<String, Object> targetMap, String key, String value) {
        if (String.isNotBlank(value)) {
            targetMap.put(key, value);
        }
    }

    /**
     * @description Utility method to get string value or empty string if null
     * @param value The value to check
     * @return The value or empty string if null
     */
    private static String getStringValue(String value) {
        return value != null ? value : '';
    }

    /**
     * @description Retrieves the contact for the account
     * @param accountId The account ID
     * @return The contact
     */
    private static Contact getContact(String accountId) {
        if (!Schema.sObjectType.Contact.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Contact records');
        }
        List<String> contactFields = new List<String>{ 'Id', 'Email', 'Phone', 'FirstName', 'LastName', 'AccountId' };

        for (String fieldName : contactFields) {
            if (!Schema.sObjectType.Contact.fields.getMap().get(fieldName).getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Contact field: ' + fieldName);
            }
        }
        List<Contact> contactList = [
            SELECT Id, Email, Phone, FirstName, LastName, AccountId
            FROM Contact
            WHERE AccountId = :accountId
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        return contactList.isEmpty() ? null : contactList[0];
    }
}
