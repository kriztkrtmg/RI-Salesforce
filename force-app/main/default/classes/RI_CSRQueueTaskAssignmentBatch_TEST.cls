@isTest
public class RI_CSRQueueTaskAssignmentBatch_TEST{
    @isTest
    static void testTaskAssignmentBatch(){
        // Create test data - Queue and Users
        User currentTestUser = [Select id
                                from User
                                where id = :UserInfo.getUserId()];
        Id profileId = [SELECT Id
                        FROM Profile
                        WHERE Name = 'Standard Platform User'].Id;
        Group queueGroup = new Group(Name = 'CSR Queue', Type = 'Queue');
        insert queueGroup;
        User user1 = RI_TestUtility.createUser('User', 'A', profileId);
        user1.Id = null;
        User user2 = RI_TestUtility.createUser('User', 'B', profileId);
        user2.Id = null;
        insert new List<User>{ user1, user2 };
        System.runAs(currentTestUser){
            QueuesObject testQueue = new QueueSObject(QueueID = queueGroup.id, SobjectType = 'Task');
            insert testQueue;
        }
        // Create test data - Tasks assigned to the queue
        List<Task> tasks = new List<Task>();
        for (Integer i = 0; i < 10; i++){
            Task task = new Task(Subject = 'Test Task ' + i, ActivityDate = Date.today().addDays(i), OwnerId = queueGroup.Id);
            task.Email_Sent__c = 'No';
            task.Called_Insured__c = 'No';
            tasks.add(task) ;
        }
        insert tasks;

        // Start the batch
        Test.startTest();
        RI_CSRQueueTaskAssignmentBatch batchInstance = new RI_CSRQueueTaskAssignmentBatch();
        Database.executeBatch(batchInstance);
        Test.stopTest();

        // Verify the task assignments
        List<Task> updatedTasks = [SELECT Id, OwnerId
                                   FROM Task
                                   WHERE Id IN:tasks];
        for (Task updatedTask : updatedTasks){
            System.assertNotEquals(queueGroup.Id, updatedTask.OwnerId, 'Task should not be assigned to the queue after batch execution.');
        }
    }

}