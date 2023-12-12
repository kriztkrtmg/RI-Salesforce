@SuppressWarnings( 'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.AvoidGlobalModifier, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock' )
global class RI_UpdateTaskBatch implements Database.Batchable<sObject>, Database.Stateful {

    Map<String, Id> accountMap = new Map<String, Id>();
    Map<String, Id> policyMap = new Map<String, Id>();
    Map<String, Id> partnerMap = new Map<String, Id>();

    global Database.QueryLocator start(Database.BatchableContext bc) {
        // Query tasks with Legacy_WhoId__c or Legacy_WhatId__c that need to be updated
        return Database.getQueryLocator([
            SELECT Id, WhoId, WhatId, Legacy_WhoId__c, Legacy_WhatId__c
            FROM Task
            WHERE (Legacy_WhoId__c != null OR Legacy_WhatId__c != null)
        ]);
    }

    global void execute(Database.BatchableContext bc, List<Task> scope) {
        Set<Id> uniqueTaskIds = new Set<Id>();
        List<Task> tasksToUpdate = new List<Task>();
        Set<String> legacyAccountIdsInScope = new Set<String>();
        Set<String> legacyPolicyOpportunityIdsInScope = new Set<String>();
        Set<String> legacyPartnerIdsInScope = new Set<String>();

        for (Task tk : scope) {
            String legacyWhatIdPrefix = tk.Legacy_WhatId__c.substring(0, 3);
            switch on legacyWhatIdPrefix {
                when '001' {
                    legacyAccountIdsInScope.add(tk.Legacy_WhatId__c);
                }
                when '006', 'a0H' {
                    legacyPolicyOpportunityIdsInScope.add(tk.Legacy_WhatId__c);
                }
                when 'a1f' {
                    legacyPartnerIdsInScope.add(tk.Legacy_WhatId__c);
                }
                when else {
                    //do nothing
                }
            }
        }

        // Populate accountMap, policyMap, and partnerMap for efficient lookups
        for (Account acc : [SELECT Id, Legacy_AccountId__c FROM Account WHERE Legacy_AccountId__c IN :legacyAccountIdsInScope]) {
            accountMap.put(acc.Legacy_AccountId__c, acc.Id);
        }

        for (VRNA__Policy__c policy : [SELECT Id, Legacy_PolicyId__c, Legacy_OpportunityId__c FROM VRNA__Policy__c WHERE Legacy_PolicyId__c IN :legacyPolicyOpportunityIdsInScope OR Legacy_OpportunityId__c IN :legacyPolicyOpportunityIdsInScope]) {
            if (policy.Legacy_PolicyId__c != null) {
                policyMap.put(policy.Legacy_PolicyId__c, policy.Id);
            }
            if (policy.Legacy_OpportunityId__c != null) {
                policyMap.put(policy.Legacy_OpportunityId__c, policy.Id);
            }
        }

        for (Partner__c partner : [SELECT Id, Legacy_PartnerId__c FROM Partner__c WHERE Legacy_PartnerId__c IN :legacyPartnerIdsInScope]) {
            if(partner.Legacy_PartnerId__c != null){
            partnerMap.put(partner.Legacy_PartnerId__c, partner.Id);
            }
		}

        List<Id> taskWhoIds = new List<Id>();
        for (Task task : scope) {
            if (task.Legacy_WhoId__c != null){
            	taskWhoIds.add(task.Legacy_WhoId__c);
            }
        }

        List<Contact> contacts = [SELECT Id, Legacy_ContactId__c FROM Contact WHERE Legacy_ContactId__c IN :taskWhoIds];
        Map<Id, Id> contactMap = new Map<Id, Id>();
        for(Contact contact : contacts){
            if (contact.Legacy_ContactId__c != null){
            contactMap.put(contact.Legacy_ContactId__c, contact.Id);
            }
        }

        for (Task task : scope) {
            // Update WhoId based on Contact.Legacy_ContactId__c
            if (task.Legacy_WhoId__c != null) {
                Id contactId = contactMap.get(task.Legacy_WhoId__c);
                if (contactId != null) {
                    task.WhoId = contactId;
                    tasksToUpdate.add(task);
                }
            }

            // Update WhatId based on different objects
            if (task.Legacy_WhatId__c != null && task.WhatId == null) {
                String legacyWhatIdPrefix = task.Legacy_WhatId__c.substring(0, 3); // Extract first 3 characters

                switch on legacyWhatIdPrefix {
                    when '001' {
                        // Lookup from Account
                        if (accountMap.containsKey(task.Legacy_WhatId__c)) {
                            task.WhatId = accountMap.get(task.Legacy_WhatId__c);
                            tasksToUpdate.add(task);
                        }
                    }
                    when '006', 'a0H' {
                        // Lookup from VRNA_Policy__c
                        if (policyMap.containsKey(task.Legacy_WhatId__c)) {
                            task.WhatId = policyMap.get(task.Legacy_WhatId__c);
                            tasksToUpdate.add(task);
                        }
                    }
                    when 'a1f' {
                        // Lookup from Partner__c
                        if (partnerMap.containsKey(task.Legacy_WhatId__c)) {
                            task.WhatId = partnerMap.get(task.Legacy_WhatId__c);
                            tasksToUpdate.add(task);
                        }
                    }
                    when else {
                        // Handle other cases if needed
                    }
                }
            }
        }
		
        Set<Task> uniqueTasksSet = new Set<Task>(tasksToUpdate);
		tasksToUpdate = new List<Task>(uniqueTasksSet);
        
        if (!tasksToUpdate.isEmpty()) {
            update tasksToUpdate;
        }
    }

    global void finish(Database.BatchableContext bc) {
        // Your finish logic here
    }
}