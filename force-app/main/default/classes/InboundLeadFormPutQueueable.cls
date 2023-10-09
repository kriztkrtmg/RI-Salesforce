public with sharing class InboundLeadFormPutQueueable implements Queueable, Database.AllowsCallouts{
    public Map<Id, InboundLeadFormPutRequest> requestsByIds;

    public InboundLeadFormPutQueueable(Map<Id, InboundLeadFormPutRequest> requestsByInboundLeadFormIds){
        this.requestsByIds = requestsByInboundLeadFormIds;
    }

    public void execute(QueueableContext context) {
        // Here we take the first PUT Request from the list, call the InboundLeadFormService method
        // to make the HTTP callout, then set fields on the Inbound_Lead_Form__c object and update
        List<Inbound_Lead_Form__c> inboundLeadFormsToUpdate = new List<Inbound_Lead_Form__c>();
        List<Id> inboundLeadFormIds = new List<Id>(this.requestsByIds.keySet());
        Map<Id, Inbound_Lead_Form__c> inboundLeadFormsByIds = new Map<Id, Inbound_Lead_Form__c>(
                InboundLeadFormSelector.getInboundLeadFormsFromIds(inboundLeadFormIds)
        );

        for (InboundLeadFormPutRequest putRequest : this.requestsByIds.values()) {
            if (Limits.getLimitCallouts() > 0) {
                try{
                Inbound_Lead_Form__c inboundLeadForm = inboundLeadFormsByIds.get(putRequest.insuredFormId);
                InboundLeadFormPutResponse response = InboundLeadFormService.makeInboundLeadFormPutCallout(putRequest);
                inboundLeadForm.QR_Code__c = response.qrCode;
                inboundLeadForm.UUID__c = response.campaignId;
                inboundLeadForm.Link__c = response.link;

                // Now to remove from the map
                this.requestsByIds.remove(putRequest.insuredFormId);

                // And adding the Inbound_Lead_Form__c object to update
                inboundLeadFormsToUpdate.add(inboundLeadForm);
                } catch(Exception ex) {
                    // Remove from the map if there are any exceptions
                    this.requestsByIds.remove(putRequest.insuredFormId);
                    Logger.error(ex.getMessage(), ex); 
                    Logger.saveLog(); 
                }
            } else {
                break;
            }
        }

        try {
            update inboundLeadFormsToUpdate;
        } catch(Exception ex) {
            Logger.error(ex.getMessage(), ex); 
            Logger.saveLog(); 
        }

        // Chaining this job to the next one and passing in the rest of the InboundLeadFormPostRequests.
        if (!this.requestsByIds.isEmpty()) {
            System.enqueueJob(new InboundLeadFormPutQueueable(this.requestsByIds));
        }
    }
}