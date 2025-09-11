/**
 * @description Queueable class for processing policy short link updates in batch contexts
 */
@SuppressWarnings('PMD.QueueableWithoutFinalizer')
public class PolicyShortLinkUpdateQueueable implements Queueable, Database.AllowsCallouts {
    private List<Id> policyIds;

    /**
     * @description Constructor
     * @param policyIds List of policy IDs to process
     */
    public PolicyShortLinkUpdateQueueable(List<Id> policyIds) {
        this.policyIds = policyIds;
    }

    /**
     * @description Executes the queueable job
     * @param context The queueable context
     */
    public void execute(QueueableContext context) {
        try {
            RI_PolicyShortLinkUpdateHelper.processShortLinkUpdates(policyIds);
        } catch (Exception ex) {
            Logger.error('Error in PolicyShortLinkUpdateQueueable execution', ex.getMessage());
            Logger.saveLog();
            throw ex;
        }
    }
}
