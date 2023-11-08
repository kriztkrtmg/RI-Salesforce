public with sharing class RI_SyncScheduleQueueable implements Queueable {

    private Id policyId;
    private List<SObject> assetSObject;
    
    public RI_SyncScheduleQueueable(Id policyId, List<SObject> assetSObject){
        this.policyId = policyId;
        this.assetSObject = assetSObject;
    }
    
    public void execute(QueueableContext context) {
        System.debug('The policyId is : ' + policyId);
        System.debug('The assetSObject is : ' + assetSObject);
    }
}