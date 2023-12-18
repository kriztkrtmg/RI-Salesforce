public class RI_CSRQueueTaskAssignmentBatch implements Database.Batchable<sObject>, Database.AllowsCallouts{
    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        String query = 'SELECT Id, OwnerId, Status, VRNA__User_Assigned__c, ActivityDate FROM Task WHERE Owner.Name = \'CSR Queue\' AND Status != \'Completed\' ORDER BY ActivityDate';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<Task> tasks){
        String queueDeveloperName = 'CSR_Queue';
        List<User> usersInCSRQueue = [SELECT Id
                                      FROM User
                                      WHERE Id IN (SELECT UserOrGroupId
                                                   FROM GroupMember
                                                   WHERE Group.DeveloperName = :queueDeveloperName)];
        System.debug(JSON.serialize(usersInCSRQueue));
        // Distribute tasks in round-robin fashion among users while maintaining order by ActivityDate
        List<Task> tasksToUpdate = new List<Task>();
        Integer userIndex = 0;

        for (Task task : tasks){
            // Assign the task to the current user
            task.OwnerId = usersInCSRQueue[userIndex].Id;
            tasksToUpdate.add(task) ;

            // Move to the next user (cycling back to the first user if at the end)
            userIndex = Math.Mod((userIndex + 1),usersInCSRQueue.size());
        }

        // Update tasks with new owners
        update tasksToUpdate;
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_CSRQueueTaskAssignmentBatch Batch completed');
        Logger.saveLog();
    }

}