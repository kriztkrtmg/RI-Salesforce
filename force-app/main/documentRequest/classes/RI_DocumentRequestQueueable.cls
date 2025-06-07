/**
 * @description Queueable class for processing document requests asynchronously.
 * Handles making callouts to external services and updating document request records.
 * @author            : Binod Mishra
 * @group             : Document Request
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_DocumentRequestQueueable implements Queueable, Database.AllowsCallouts {
	/** @description Map of document request IDs to their payload objects */
	public Map<Id, RI_DocumentRequestPayload> formRequests;

	/**
	 * @description Constructor for the queueable class
	 * @param formRequests Map of document request IDs to their payload objects
	 */
	public RI_DocumentRequestQueueable(Map<Id, RI_DocumentRequestPayload> formRequests) {
		this.formRequests = formRequests;
	}

	/**
	 * @description Executes the queueable job, processing document requests and making callouts
	 * @param context The QueueableContext provided by the system
	 */
	public void execute(QueueableContext context) {
		List<Document_Request__c> docRequestsToUpdate = new List<Document_Request__c>();
		List<Document_Request__c> documentRequests = RI_DocumentRequestSelector.getDocumentRequestByIds(
			this.formRequests.keySet()
		);
		Map<Id, Document_Request__c> documentRequestsByIds = new Map<Id, Document_Request__c>(documentRequests);

		for (RI_DocumentRequestPayload request : this.formRequests.values()) {
			if (Limits.getLimitCallouts() > 0) {
				Document_Request__c docRequest = documentRequestsByIds.get(request.documentRequestId);
				try {
					RI_DocumentRequestService.ResponseWrapper response = RI_DocumentRequestService.makeDocumentRequestCallout(
						request
					);
					if (response.status != null) {
						docRequest.Document_Request_Link__c = response.data.link;
						docRequest.Status__c = 'Sent';
					} else {
						docRequest.Status__c = 'Error';
					}

					this.formRequests.remove(request.documentRequestId);
					docRequestsToUpdate.add(docRequest);
				} catch (Exception ex) {
					this.formRequests.remove(request.documentRequestId);
					docRequest.Status__c = 'Error';
					docRequestsToUpdate.add(docRequest);
					Logger.error(ex.getMessage(), ex);
					Logger.saveLog();
				}
			} else {
				break;
			}
		}

		try {
			update docRequestsToUpdate;
		} catch (Exception ex) {
			Logger.error(ex.getMessage(), ex);
			Logger.saveLog();
		}

		if (!this.formRequests.isEmpty() && !Test.isRunningTest()) {
			System.enqueueJob(new RI_DocumentRequestQueueable(this.formRequests));
		}
	}
}
