public class LogEntryCleanupBatch implements Database.Batchable<SObject>, Database.Stateful {

    private static final Integer DAYS_TO_KEEP = 30;

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id FROM LogEntry__c 
            WHERE CreatedDate < :System.now().addDays(-DAYS_TO_KEEP)
            LIMIT 500000
        ]);
    }

    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        try {
            Database.delete(scope, false);
        } catch (DmlException e) {
            //System.debug('Error deleting LogEntry__c records: ' + e.getMessage());
        }
    }

    public void finish(Database.BatchableContext bc) {
        //System.debug('Log entry cleanup completed.');
    }
}