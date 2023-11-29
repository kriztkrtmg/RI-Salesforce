public with sharing class RI_DocumentRequestQueueable implements Queueable, Database.AllowsCallouts{
    public Map<Id, RI_DocumentRequestPayload> formRequests;

    public RI_DocumentRequestQueueable(Map<Id, RI_DocumentRequestPayload> formRequests) {
        this.formRequests = formRequests;
    }
	
    public void execute(QueueableContext context) {
        List<Document_Request__c> docRequestsToUpdate = new List<Document_Request__c>();
        List<Document_Request__c> documentRequests = RI_DocumentRequestSelector.getDocumentRequestByIds(this.formRequests.keySet());
        Map<Id, Document_Request__c> documentRequestsByIds = new Map<Id, Document_Request__c>(documentRequests);

        for (RI_DocumentRequestPayload request : this.formRequests.values()) {
            if (Limits.getLimitCallouts() > 0) {
                try {
                    Document_Request__c docRequest = documentRequestsByIds.get(request.documentRequestId);
                    RI_DocumentRequestService.ResponseWrapper response = RI_DocumentRequestService.makeDocumentRequestCallout(request);
                    if(response.status != null){
                        docRequest.Document_Request_Link__c = response.data.link;
                        docRequest.Status__c = 'Sent';
                    } else{
                        docRequest.Status__c = 'Error';
                    }

                    this.formRequests.remove(request.documentRequestId);
                    docRequestsToUpdate.add(docRequest);

                } catch(Exception ex) {
                    Logger.error(ex.getMessage(), ex); 
                    Logger.saveLog(); 
                }
            } else {
                break;
            }
        }

        try {
            update docRequestsToUpdate;
        } catch(Exception ex) {
            Logger.error(ex.getMessage(), ex); 
            Logger.saveLog(); 
        }

        if (!this.formRequests.isEmpty() && !Test.isRunningTest()) {
            System.enqueueJob(new RI_DocumentRequestQueueable(this.formRequests));
        }
    }
}