/**
 * @description       : 
 * @author            : Arijeet
 * @group             : 
 * @last modified on  : 10-05-2024
**/
public class RI_TaskSLAUpdateBatch implements Database.Batchable<sObject> {
    
    private Datetime dateStart;

    // Constructor to accept the date parameter
    public RI_TaskSLAUpdateBatch(Datetime dateStart) {
        this.dateStart = dateStart;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        String query =  'SELECT Id, SLA_1__c ' +
                        'FROM Task WHERE createdDate > :dateStart ' +
                        'ORDER BY createdDate DESC';

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<Task> scope) {
        Logger.info('RI_TaskSLAUpdateBatch started for ' + scope.size() + ' records');
		Logger.saveLog();
        // If there are records, process them
        if (scope.size() > 0) {  
            new RI_Task(scope, null).batchUpdateSLA1ForTask(scope);
        }
    }

    public void finish(Database.BatchableContext bc) {
        Logger.info('RI_TaskSLAUpdateBatch run Completed');
		Logger.saveLog();
    }
}