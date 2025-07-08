/**
 * @description       : Controller for RI_LinkedContactsSummary component
 * @author            : Arijeet
 * @group             : Contact Management
 * @last modified on  : 07-04-2025
 * @last modified by  : Arijeet
 **/
public with sharing class RI_LinkedContactsController {
    @AuraEnabled(cacheable=true)
    /**
     * @description       : Get all contacts linked to the given account
     * @param accountId   : Account Id
     * @return            : List of contacts
     */
    public static List<Contact> getContactsOnAccount(Id accountId) {
        if (accountId == null) {
            return new List<Contact>();
        }
        if (!Schema.sObjectType.Account.isAccessible() || !Schema.sObjectType.Contact.isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to access Account or Contact records.');
        }
        return [
            SELECT
                Name,
                Email,
                Phone,
                Account.Id,
                Birthdate,
                Title,
                VRNA__Primary_Role__c,
                MailingAddress,
                LastModifiedDate,
                RecordTypeId,
                RecordType.Name
            FROM Contact
            WHERE AccountId = :accountId
            ORDER BY Name, LastModifiedDate DESC
        ];
    }
}
