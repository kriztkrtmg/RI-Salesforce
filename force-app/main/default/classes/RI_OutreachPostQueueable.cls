public with sharing class RI_OutreachPostQueueable implements Queueable, Database.AllowsCallouts {
    private RI_OutreachFormMeta outreachFormMeta;
    private Queueable nextQueueable;

    public RI_OutreachPostQueueable(RI_OutreachFormMeta outreachFormMeta) {
        this.outreachFormMeta = outreachFormMeta;
    }
    
    public void setNextQueueable(Queueable nextQueueable) {
        this.nextQueueable = nextQueueable;
    }

    public void execute(QueueableContext context) {

        if (Limits.getLimitCallouts() > 0) {
        	List<Outreach__c> outreachesToUpdate = processOutreach(outreachFormMeta.outreach);
            
          	if (!outreachesToUpdate.isEmpty()) {
            	updateOutreaches(outreachesToUpdate);
        	}
        }
        
        if (nextQueueable != null) {
            System.enqueueJob(nextQueueable);
        }
    }

    private List<Outreach__c> processOutreach(Outreach__c outreach) {
        List<Outreach__c> outreachesToUpdate = new List<Outreach__c>();

        User agent = outreachFormMeta.agents.get(outreach.OwnerId);
        Account account = outreachFormMeta.accounts.get(outreach.Account__c);
        Contact contact = outreachFormMeta.contacts.get(outreach.Contact__c);

        if (agent != null && account != null && contact != null) {
            Outreach__c outreachToUpdate;
            try {    
                    
                RI_OutreachPostRequest postRequest = RI_OutreachPostRequest.mapOutreachToPostRequest(agent, account, contact, outreach);
                RI_OutreachPostResponse response = RI_OutreachFormService.makeOutreachPostCallout(postRequest);

                if (response != null && !String.isBlank(response.link)) {
                    outreachToUpdate = new Outreach__c(Id = outreach.Id, Outreach_URL__c = response.link, Status__c = 'SENT');
                } else {
                    outreachToUpdate = new Outreach__c(Id = outreach.Id, Status__c = 'ERROR');
                }
                
            } catch (Exception ex) {
                Logger.error(ex.getMessage(), ex);
                outreachToUpdate = new Outreach__c(Id = outreach.Id, Status__c = 'ERROR');
            }
            outreachesToUpdate.add(outreachToUpdate);
        }
        return outreachesToUpdate;
    }

    private void updateOutreaches(List<Outreach__c> outreachesToUpdate) {
        try {
            update outreachesToUpdate;
        } catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
    }
}