/**
 * @description       :
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 03-03-2026
 * @last modified by  : Ranjan Koirala
 **/
public without sharing class RI_PartnerContactFetcher {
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
