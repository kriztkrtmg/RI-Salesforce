@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock' )
public class RI_UpdateAccountFieldsBatch implements Database.Batchable<sObject> {
    public Database.QueryLocator start(Database.BatchableContext context) {
        // Construct a SOQL query to retrieve the records you want to process
        String query = 'SELECT Id, Legacy_OutreachId__c, Legacy_PartnerId__c, Legacy_Inbound_Lead_FormId__c, Legacy_LeadId__c ' +
                       'FROM Account ' +
                       'WHERE (Legacy_OutreachId__c != null OR Legacy_PartnerId__c != null OR Legacy_Inbound_Lead_FormId__c != null)';
        System.debug('Query for start method: ' + query); // Add a debug statement
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext context, List<Account> scope) {
        // Create maps to store the Ids of related records (Outreach__c, Partner__c, Inbound_Lead_Form__c)
        Map<String, Id> outreachIdMap = new Map<String, Id>();
        Map<String, Id> partnerIdMap = new Map<String, Id>();
        Map<String, Id> inboundLeadFormIdMap = new Map<String, Id>();
        
        // Account Ids in Scope
        Set<Id> accountIds = new Set<Id>();
        for (Account account : scope) {
            if (account.Id != null) {
        		accountIds.add(account.Id);
            }
        }
        System.debug('Account Ids in scope: ' + accountIds); // Add a debug statement
        
        //Outreach Ids in Scope
        Set<String> OutreachIds = new Set<String>();
        for (Account account : scope) {
            if (account.Legacy_OutreachId__c != null){
            OutreachIds.add(account.Legacy_OutreachId__c);
            }
        }
        System.debug('Outreach Ids in scope: ' + OutreachIds); // Add a debug statement

        //Partner Ids in Scope
        Set<String> PartnerIds = new Set<String>();
        for (Account account : scope) {
            if (account.Legacy_PartnerId__c != null){
            PartnerIds.add(account.Legacy_PartnerId__c);
            }
        }
        System.debug('Partner Ids in scope: ' + PartnerIds); // Add a debug statement

        //IBLF Ids in Scope
        Set<String> InboundLeadIds = new Set<String>();
        for (Account account : scope) {
            if (account.Legacy_Inbound_Lead_FormId__c != null){
            InboundLeadIds.add(account.Legacy_Inbound_Lead_FormId__c);
            }
        }
        System.debug('IBLF Ids in scope: ' + InboundLeadIds); // Add a debug statement
        
        // Query Outreach__c, Partner__c, and Inbound_Lead_Form__c records
        for (Outreach__c outreach : [SELECT Id, Legacy_OutreachId__c FROM Outreach__c WHERE Legacy_OutreachId__c IN :OutreachIds]) {
            if(outreach.Legacy_OutreachId__c != null){
            outreachIdMap.put(outreach.Legacy_OutreachId__c, outreach.Id);
            }
        }
        
        System.debug('Outreach Id Map: ' + outreachIdMap); // Add a debug statement
        
        for (Partner__c partner : [SELECT Id, Legacy_PartnerId__c FROM Partner__c WHERE Legacy_PartnerId__c IN :PartnerIds]) {
            if(partner.Legacy_PartnerId__c != null){
            partnerIdMap.put(partner.Legacy_PartnerId__c, partner.Id);
            }
        }
        
        System.debug('Partner Id Map: ' + partnerIdMap); // Add a debug statement

        for (Inbound_Lead_Form__c leadForm : [SELECT Id, Legacy_Inbound_Lead_FormId__c FROM Inbound_Lead_Form__c WHERE Legacy_Inbound_Lead_FormId__c IN :InboundLeadIds]) {
            if(leadForm.Legacy_Inbound_Lead_FormId__c != null){
            	inboundLeadFormIdMap.put(leadForm.Legacy_Inbound_Lead_FormId__c, leadForm.Id);
            }
        }
        
        System.debug('Inbound Lead Form Id Map: ' + inboundLeadFormIdMap); // Add a debug statement

        // Update Account records with the retrieved Ids
        List<Account> accountsToUpdate = new List<Account>();
        for (Account account : scope) {
            if (outreachIdMap.containsKey(account.Legacy_OutreachId__c)) {
                account.Outreach__c = outreachIdMap.get(account.Legacy_OutreachId__c);
            }
            if (partnerIdMap.containsKey(account.Legacy_PartnerId__c)) {
                account.Partner__c = partnerIdMap.get(account.Legacy_PartnerId__c);
            }
            if (inboundLeadFormIdMap.containsKey(account.Legacy_Inbound_Lead_FormId__c)) {
                account.Inbound_Lead_Form__c = inboundLeadFormIdMap.get(account.Legacy_Inbound_Lead_FormId__c);
            }
            accountsToUpdate.add(account);
        }
        
        System.debug('Accounts to Update: ' + accountsToUpdate); // Add a debug statement

        // Update the Account records in bulk
        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }

    public void finish(Database.BatchableContext context) {
        // Implement any post-processing logic here
    }
}