public with sharing class RI_OutreachTriggerHandler {
    public static void handleOutreachForms(List<Outreach__c> newOutreachList) {
        Set<Id> ownerIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();

        for (Outreach__c outreach : newOutreachList) {
            ownerIds.add(outreach.OwnerId);
            accountIds.add(outreach.Account__c);
        }

        Map<Id, User> ownersMap = getOwnersMap(ownerIds);
        Map<Id, Account> accountsMap = getAccountsMap(accountIds);

        if (ownersMap.isEmpty() || accountsMap.isEmpty()) {
            return;
        }

        enqueueOutreachQueueable(newOutreachList, ownersMap, accountsMap);
    }

    private static Map<Id, User> getOwnersMap(Set<Id> ownerIds) {
        return new Map<Id, User>([SELECT Id, FirstName, LastName, Email, Phone, Name, MediumPhotoUrl FROM User WHERE Id IN :ownerIds]);
    }

    private static Map<Id, Account> getAccountsMap(Set<Id> accountIds) {
        return new Map<Id, Account>([SELECT Id, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Email__c, Phone, VRNA__Gender__c, VRNA__Birthdate__c FROM Account WHERE Id IN :accountIds]);
    }

    private static void enqueueOutreachQueueable(List<Outreach__c> newOutreachList, Map<Id, User> ownersMap, Map<Id, Account> accountsMap) {
        RI_OutreachPostQueueable nextQueueable = null;
        RI_OutreachPostQueueable firstQueueable = null;

        for (Outreach__c outreach : newOutreachList) {
            RI_OutreachFormMeta outreachFormMeta = new RI_OutreachFormMeta();

            outreachFormMeta.agents = ownersMap;
            outreachFormMeta.accounts = accountsMap;
            outreachFormMeta.outreach = outreach;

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