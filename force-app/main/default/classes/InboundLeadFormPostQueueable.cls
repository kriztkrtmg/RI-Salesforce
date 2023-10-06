public with sharing class InboundLeadFormPostQueueable implements Queueable, Database.AllowsCallouts {
    public Map<Id, InboundLeadFormPostRequest> requestsByIds;

    public InboundLeadFormPostQueueable(Map<Id, InboundLeadFormPostRequest> requestByInboundLeadFormIds) {
        this.requestsByIds = requestByInboundLeadFormIds;
    }

    public void execute(QueueableContext context) {
        List<Inbound_Lead_Form__c> inboundLeadFormsToUpdate = new List<Inbound_Lead_Form__c>();
        List<Id> inboundLeadFormIds = new List<Id>(this.requestsByIds.keySet());
        Map<Id, Inbound_Lead_Form__c> inboundLeadFormsByIds = new Map<Id, Inbound_Lead_Form__c>(
                InboundLeadFormSelector.getInboundLeadFormsFromIds(inboundLeadFormIds)
        );

        for (InboundLeadFormPostRequest postRequest : this.requestsByIds.values()) {
            if (Limits.getLimitCallouts() > 0) {
                try {
                    Inbound_Lead_Form__c inboundLeadForm = inboundLeadFormsByIds.get(postRequest.insuredFormId);
                    InboundLeadFormPostResponse response = InboundLeadFormService.makeInboundLeadFormPostCallout(postRequest);
                    inboundLeadForm.QR_Code__c = response.qrCode;
                    inboundLeadForm.UUID__c = response.campaignId;
                    inboundLeadForm.Link__c = response.link;

                    // Now to remove from the map
                    this.requestsByIds.remove(postRequest.insuredFormId);

                    // And adding the Inbound_Lead_Form__c object to update
                    inboundLeadFormsToUpdate.add(inboundLeadForm);
                } catch(Exception ex) {
                    // Remove from the map if there are any exceptions
                    this.requestsByIds.remove(postRequest.insuredFormId);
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
            System.enqueueJob(new InboundLeadFormPostQueueable(this.requestsByIds));
        }
    }

}