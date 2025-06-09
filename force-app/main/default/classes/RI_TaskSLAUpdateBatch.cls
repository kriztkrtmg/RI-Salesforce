/**
 * @description Batch class for updating Task SLA values.
 * Processes tasks created after a specified date and updates their SLA_1__c field.
 * This batch job is used to recalculate SLA values for tasks based on their creation date,
 * type, and other relevant factors. It processes tasks in batches to handle large volumes
 * efficiently and updates the SLA_1__c field through the RI_Task class's batch processing logic.
 * 
 * The batch job:
 * - Filters tasks created after the specified date
 * - Processes tasks in configurable batch sizes
 * - Updates SLA values based on task type and business rules
 * - Logs processing information for monitoring
 * 
 * @author            : Arijeet
 * @group             : Task Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
public class RI_TaskSLAUpdateBatch implements Database.Batchable<sObject> {
    
    /** @description Start date for filtering tasks to process */
    private Datetime dateStart;

    /**
     * @description Constructor for the batch class
     * @param dateStart The start date to filter tasks from
     */
    public RI_TaskSLAUpdateBatch(Datetime dateStart) {
        this.dateStart = dateStart;
    }

    /**
     * @description Start method for the batch process
     * @param bc The batchable context
     * @return Database.QueryLocator Query locator for tasks created after dateStart
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        String query =  'SELECT Id, SLA_1__c ' +
                        'FROM Task WHERE createdDate > :dateStart ' +
                        'ORDER BY createdDate DESC';

        return Database.getQueryLocator(query);
    }

    /**
     * @description Execute method for processing the batch of tasks
     * @param bc The batchable context
     * @param scope List of tasks to process
     */
    public void execute(Database.BatchableContext bc, List<Task> scope) {
        Logger.info('RI_TaskSLAUpdateBatch started for ' + scope.size() + ' records');
        Logger.saveLog();
        // If there are records, process them
        if (scope.size() > 0) {  
            new RI_Task(scope, null).batchUpdateSLA1ForTask(scope);
        }
    }

    /**
     * @description Finish method called after batch processing completes
     * @param bc The batchable context
     */
    public void finish(Database.BatchableContext bc) {
        Logger.info('RI_TaskSLAUpdateBatch run Completed');
        Logger.saveLog();
    }
}