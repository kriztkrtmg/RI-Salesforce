/**
 * @description       : This class is responsible for fetching contacts associated with a given partner. It retrieves the contact information based on the partner's contact reference and ensures that only contacts with valid email addresses are returned.
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 03-03-2026
 * @last modified by  : Ranjan Koirala
 **/
public without sharing class RI_PartnerContactFetcher {
    /**
     * @description Fetches contacts associated with the specified partner ID. It retrieves the contact reference from the Partner__c object and then queries for contacts that either have a matching Partner_ID__c or are directly referenced by the partner.
     *
     * @param partnerId The ID of the partner for which to fetch contacts.
     * @return A list of Contact records associated with the given partner ID, filtered to include only those with valid email addresses.
     **/
    public static List<Contact> fetchContacts(Id partnerId) {
        if (partnerId == null) {
            return new List<Contact>();
        }

        Partner__c partner = [
            SELECT Contact__c
            FROM Partner__c
            WHERE Id = :partnerId
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        Set<Id> contactIds = new Set<Id>();

        if (partner.Contact__c != null) {
            contactIds.add(partner.Contact__c);
        }

        return [
            SELECT Id, Name, Email
            FROM Contact
            WHERE Email != NULL AND (Partner_ID__c = :partnerId OR Id IN :contactIds)
            WITH SYSTEM_MODE
        ];
    }
}
