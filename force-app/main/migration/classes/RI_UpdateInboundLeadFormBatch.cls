@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.EmptyStatementBlock' )
public class RI_UpdateInboundLeadFormBatch implements Database.Batchable<sObject>, Database.Stateful {

    Map<String, Id> partnerMap = new Map<String, Id>();
    List<Inbound_Lead_Form__c> updates = new List<Inbound_Lead_Form__c>();

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query for Partner__c records where Legacy_PartnerId__c is not null
        return Database.getQueryLocator('SELECT Id, Legacy_PartnerId__c FROM Partner__c WHERE Legacy_PartnerId__c != null');
    }

    public void execute(Database.BatchableContext bc, List<Partner__c> scope) {
        // Populate the partnerMap with Partner__c records based on Legacy_PartnerId__c
        for (Partner__c partner : scope) {
            partnerMap.put(partner.Legacy_PartnerId__c, partner.Id);
        }
        
        //Partner Ids in Scope
        Set<String> PartnerIds = new Set<String>();
        for (Partner__c partner : scope) {
            PartnerIds.add(partner.Legacy_PartnerId__c);
        }
        System.debug('Partner Ids in scope: ' + PartnerIds); // Add a debug statement

        // Query for Inbound_Lead_Form__c records where Legacy_PartnerId__c is in the partnerMap keys
        List<Inbound_Lead_Form__c> inboundLeadForms = [SELECT Id, Partner__c, Legacy_PartnerId__c FROM Inbound_Lead_Form__c WHERE Legacy_PartnerId__c IN :PartnerIds];

        // Update Inbound_Lead_Form__c records with the corresponding Partner__c Id
        for (Inbound_Lead_Form__c leadForm : inboundLeadForms) {
            System.debug('Updating Inbound_Lead_Form__c record - Id: ' + leadForm.Id + ', Legacy_PartnerId__c: ' + leadForm.Legacy_PartnerId__c + ', Partner__c: ' + partnerMap.get(leadForm.Legacy_PartnerId__c));
            if (leadForm.Legacy_PartnerId__c != null){
            leadForm.Partner__c = partnerMap.get(leadForm.Legacy_PartnerId__c);
            updates.add(leadForm);
            }
}
        if (!updates.isEmpty()) {
            update updates;
        }

    }

    public void finish(Database.BatchableContext bc) {
        // Update the Inbound_Lead_Form__c records
    }
}