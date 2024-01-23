public class RI_TaskComplianceAuditDefaultBatch implements Database.Batchable<sObject> {
	 
    private static final String TASK_RT_DEVNAME_COMPLIANCE_DEFAULT = 'Compliance_Audit_Default';
    private static final String TASK_RT_DEVNAME_DEFAULT = 'Default';
    
    private static final Map<String, RecordTypeInfo> TASK_RT_DEVNAME_TO_RTI = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName();

    private static final Map<String, Id> TASK_TYPE_TO_RTID = new Map<String, Id>{
        'Compliance_Audit_Default' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_COMPLIANCE_DEFAULT).getRecordTypeId(),
        'Default' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_DEFAULT).getRecordTypeId()
    };  
    
	public Database.QueryLocator start(Database.BatchableContext batchableContext){
        Id defaultRTId = TASK_TYPE_TO_RTID.get('Default');
		String query = 'SELECT Id, RecordTypeId ' +
            'FROM Task ' +
            'WHERE Owner.Name = \'Compliance Team\' ' +
            'AND (RecordTypeId = null OR RecordTypeId = :defaultRTId) ' +
            'AND Subject LIKE \'%Compliance Audit Task%\'';

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<Task> tasks){
        
        List<Task> tasksToUpdate = new List<Task>();
        System.debug('tasks are here ' + tasks);
        
        for (Task task : tasks){
            task.RecordTypeId = TASK_TYPE_TO_RTID.get('Compliance_Audit_Default');
            tasksToUpdate.add(task);
        }
        
        if(!tasksToUpdate.isEmpty()){                                          

            List<Database.SaveResult> updateResults = Database.update(tasksToUpdate, false);

            Logger.info('RI_TaskComplianceAuditDefaultBatch Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();       
        }
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_TaskComplianceAuditDefaultBatch Batch completed');
        Logger.saveLog();
    }
    
}