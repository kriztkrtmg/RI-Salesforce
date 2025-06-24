public with sharing class RI_Outreach_HandleForms {
    public static void handleOutreachForms(List<Outreach__c> newOutreachList) {
        Set<Id> ownerIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        Set<Id> contactIds = new Set<Id>();

        for (Outreach__c outreach : newOutreachList) {
            ownerIds.add(outreach.OwnerId);
            accountIds.add(outreach.Account__c);
            contactIds.add(outreach.Contact__c);
        }

        Map<Id, User> ownersMap = new Map<Id, User>(
            [SELECT Id, FirstName, LastName, Email, Phone, Name, MediumPhotoUrl FROM User WHERE Id IN :ownerIds]
        );
        Map<Id, Account> accountsMap = new Map<Id, Account>(
            [
                SELECT
                    Id,
                    VRNA__First_Name__c,
                    VRNA__Last_Name__c,
                    VRNA__Email__c,
                    Phone,
                    VRNA__Gender__c,
                    VRNA__Birthdate__c,
                    ShippingAddress,
                    ShippingStreet,
                    ShippingCity,
                    ShippingStateCode,
                    ShippingPostalCode,
                    Mailing_County__c,
                    VRNA__Cell_Phone__c,
                    Home_Phone_Number__c,
                    VRNA__Producers_User_Record__c
                FROM Account
                WHERE Id IN :accountIds
            ]
        );
        Map<Id, Contact> contactsMap = new Map<Id, Contact>(
            [
                SELECT Id, FirstName, LastName, Email, Phone, RI_Gender__c, MobilePhone
                FROM Contact
                WHERE Id IN :contactIds
            ]
        );

        if (ownersMap.isEmpty() || accountsMap.isEmpty()) {
            return;
        }

        enqueueOutreachQueueable(newOutreachList, ownersMap, accountsMap, contactsMap);
    }

    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void enqueueOutreachQueueable(
        List<Outreach__c> newOutreachList,
        Map<Id, User> ownersMap,
        Map<Id, Account> accountsMap,
        Map<Id, Contact> contactsMap
    ) {
        RI_OutreachPostQueueable nextQueueable = null;
        RI_OutreachPostQueueable firstQueueable = null;

        for (Outreach__c outreach : newOutreachList) {
            RI_OutreachFormMeta outreachFormMeta = new RI_OutreachFormMeta();

            outreachFormMeta.agents = ownersMap;
            outreachFormMeta.accounts = accountsMap;
            outreachFormMeta.outreach = outreach;
            outreachFormMeta.contacts = contactsMap;

            RI_OutreachPostQueueable queueable = new RI_OutreachPostQueueable(outreachFormMeta);

            if (nextQueueable != null) {
                nextQueueable.setNextQueueable(queueable);
            } else {
                firstQueueable = queueable;
            }

            nextQueueable = queueable;
        }

        if (firstQueueable != null) {
            System.enqueueJob(firstQueueable);
        }
    }
}
