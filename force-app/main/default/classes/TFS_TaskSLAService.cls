/**
 * @description       : Service class for Task SLA-related operations.
 * @author            : Kishan
 * @group             : Task Trigger Services
 * @last modified on  : 13-08-2025
 * @last modified by  : Prakash
 **/

public with sharing class TFS_TaskSLAService {
    
    /**
     * @description Update assignee change date on task insert
     * @param newTasks List of Task records to update
     */
    public static void updateAssigneeChangeDateOnInsert(List<SObject> newTasks) {
        for (SObject task : newTasks) {
            Task newTask = (Task) task;
            if (newTask.OwnerId != null) {
                newTask.Assignee_Change_Date__c = DateTime.now();
            }
        }
    }

    /**
     * @description Update assignee change date on task update when owner changes
     * @param newTasks List of Task records to update
     * @param oldTasksMap Map of old Task records by Id
     */
    public static void updateAssigneeChangeDateOnUpdate(List<SObject> newTasks, Map<Id, SObject> oldTasksMap) {
        for (SObject task : newTasks) {
            Task newTask = (Task) task;
            Task oldTask = (Task) oldTasksMap.get(newTask.Id);
            if (newTask.OwnerId != oldTask.OwnerId) {
                newTask.Assignee_Change_Date__c = DateTime.now();
            }
        }
    }

    /**
     * @description Update SLA1 for tasks
     * @param tasks List of Task records to update
     * @param oldTasksMap Map of old Task records by Id
     */
    public static void updateSLA1ForTask(List<SObject> tasks, Map<Id, SObject> oldTasksMap) {
        for (SObject task : tasks) {
            Task taskRecord = (Task) task;
            if (shouldUpdateSLA(taskRecord, oldTasksMap)) {
                updateTaskSLA(taskRecord, oldTasksMap);
            }
        }
    }

    /**
     * @description Determine if SLA should be updated for task
     * @param task Task record to check
     * @param oldTasksMap Map of old Task records by Id
     * @return Boolean True if SLA should be updated
     */
    private static Boolean shouldUpdateSLA(Task task, Map<Id, SObject> oldTasksMap) {
        if (task.Service_Request_Type__c == null && task.Type == null) {
            return false;
        }

        if (oldTasksMap != null) {
            Task oldTask = (Task) oldTasksMap.get(task.Id);
            return task.Type != oldTask.Type || task.Service_Request_Type__c != oldTask.Service_Request_Type__c;
        }

        return true;
    }

    /**
     * @description Update SLA for a single task
     * @param task Task record to update
     * @param oldTasksMap Map of old Task records by Id
     */
    private static void updateTaskSLA(Task task, Map<Id, SObject> oldTasksMap) {
        String taskType = task.Type != null ? task.Type.trim() : '';
        String srType = task.Service_Request_Type__c != null ? task.Service_Request_Type__c.trim() : '';
        DateTime startTime = TFS_SLACalculator.getStartTime(task, oldTasksMap);

        DateTime slaDate = TFS_SLACalculator.calculateSLADate(taskType, srType, startTime);

        if (slaDate != null) {
            task.SLA_1__c = slaDate;
        } else if (oldTasksMap != null && ((Task) oldTasksMap.get(task.Id)).SLA_1__c != null) {
            task.SLA_1__c = null;
        }

        // Set Activity Date for specified service request types based on 3PM cutoff logic
        Date activityDate = TFS_SLACalculator.calculateActivityDateForTask(task, oldTasksMap);
        if (activityDate != null) {
            task.ActivityDate = activityDate;
        }
    }

    /**
     * @description Calculate SLA1 due date for a task (public method for external use)
     * @param startDateTime Start date time for SLA calculation
     * @param slaHours Number of SLA hours
     * @param isFivePMTask Whether this is a 5PM task
     * @return DateTime SLA due date
     */
    public static DateTime calculateTaskSL1(DateTime startDateTime, Decimal slaHours, Boolean isFivePMTask) {
        return TFS_SLACalculator.calculateTaskSL1(startDateTime, slaHours, isFivePMTask);
    }
}
