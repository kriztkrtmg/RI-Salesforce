/**
 * @description       : Service class for Task SLA-related operations.
 * @author            : Kishan
 * @group             : Task Trigger Services
 * @last modified on  : 08-05-2025
 * @last modified by  : Kishan
 **/

public with sharing class TFS_TaskSLAService {
    // SLA configuration maps
    private static final Map<String, Integer> MANUAL_TASK_HOURS = new Map<String, Integer>{
        'Cross-sell' => 16,
        'Document Collection' => 16,
        'Internal Audit' => 16,
        'Premium Audit' => 16,
        'Win Back' => 16,
        'Carrier Notifications' => 8,
        'Claim' => 8,
        'Loss Runs' => 8,
        'Remarket Request' => 8,
        'Renewal' => 8,
        'Non Renewal' => 8,
        'Change Request' => 2
    };

    private static final Set<String> MANUAL_5PM_TASKS = new Set<String>{
        'Billing',
        'Cancellation',
        'Certificates',
        'Mortgagee Change',
        'Policy Related Query',
        'Policy Payment Inquiry',
        'Save Cancellation'
    };

    private static final Map<String, Integer> SERVICE_TASK_HOURS = new Map<String, Integer>{
        'Carrier Underwriting Memos' => 8,
        'Claim' => 8,
        'Remarket Request' => 8,
        'Change Request' => 2,
        'Inspection Related' => 24
    };

    private static final Set<String> SERVICE_5PM_TASKS = new Set<String>{
        'Billing Inquiry',
        'Cancellation',
        'Certificates',
        'Mortgagee Change',
        'Policy Related Query',
        'Policy Payment Inquiry',
        'Renewal Query',
        'ID Cards / Proof of Insurance',
        'New Policy Inquiry',
        'General Inquiry',
        'Change Request',
        'Renewals Related',
        'Add / Remove Vehicles',
        'Add / Remove Drivers'
    };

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
        DateTime startTime = getStartTime(task, oldTasksMap);

        DateTime slaDate = calculateSLADate(taskType, srType, startTime);

        if (slaDate != null) {
            task.SLA_1__c = slaDate;
        } else if (oldTasksMap != null && ((Task) oldTasksMap.get(task.Id)).SLA_1__c != null) {
            task.SLA_1__c = null;
        }

        // Set Activity Date for specified service request types based on 3PM cutoff logic
        if (SERVICE_5PM_TASKS.contains(srType)) {
            // Use creation time for Activity Date calculation with working hours adjustment
            DateTime creationTime = task.CreatedDate != null ? task.CreatedDate : 
                                  (oldTasksMap != null && oldTasksMap.get(task.Id) != null ? 
                                   ((Task) oldTasksMap.get(task.Id)).CreatedDate : System.now());
            
            // Apply working hours adjustment
            DateTime adjustedCreationTime = adjustToWorkingHours(creationTime);
            Date activityDate = calculateActivityDate(adjustedCreationTime);
            if (activityDate != null) {
                task.ActivityDate = activityDate;
            }
        }
    }

    /**
     * @description Get start time for SLA calculation
     * @param task Task record
     * @param oldTasksMap Map of old Task records by Id
     * @return DateTime Start time for SLA calculation
     */
    private static DateTime getStartTime(Task task, Map<Id, SObject> oldTasksMap) {
        if (task.CreatedDate != null) {
            return task.CreatedDate;
        }
        if (oldTasksMap != null && oldTasksMap.get(task.Id) != null) {
            Task oldTask = (Task) oldTasksMap.get(task.Id);
            if (oldTask.CreatedDate != null) {
                return oldTask.CreatedDate;
            }
        }
        return System.now();
    }

    /**
     * @description Calculate SLA date based on task type and service request type
     * @param taskType Task type
     * @param srType Service request type
     * @param startTime Start time for calculation
     * @return DateTime SLA due date or null if no SLA applies
     */
    private static DateTime calculateSLADate(String taskType, String srType, DateTime startTime) {
        if (MANUAL_TASK_HOURS.containsKey(taskType)) {
            return calculateTaskSL1(startTime, MANUAL_TASK_HOURS.get(taskType), false);
        }
        if (MANUAL_5PM_TASKS.contains(taskType)) {
            return calculateTaskSL1(startTime, 0, true);
        }
        if (SERVICE_TASK_HOURS.containsKey(srType)) {
            return calculateTaskSL1(startTime, SERVICE_TASK_HOURS.get(srType), false);
        }
        if (SERVICE_5PM_TASKS.contains(srType)) {
            return calculateTaskSL1(startTime, 0, true);
        }
        return null;
    }

    /**
     * @description Calculate SLA1 due date for a task
     * @param startDateTime Start date time for SLA calculation
     * @param slaHours Number of SLA hours
     * @param isFivePMTask Whether this is a 5PM task
     * @return DateTime SLA due date
     */
    public static DateTime calculateTaskSL1(DateTime startDateTime, Decimal slaHours, Boolean isFivePMTask) {
        DateTime adjustedStart = adjustToWorkingHours(startDateTime);

        if (isFivePMTask) {
            return calculateFivePMSLA(adjustedStart);
        }

        return calculateStandardSLA(adjustedStart, slaHours);
    }

    /**
     * @description Adjust start time to working hours
     * @param startTime Original start time
     * @return DateTime Adjusted start time within working hours
     */
    private static DateTime adjustToWorkingHours(DateTime startTime) {
        DateTime workStart = DateTime.newInstance(startTime.date(), Time.newInstance(9, 0, 0, 0));
        DateTime workEnd = DateTime.newInstance(startTime.date(), Time.newInstance(17, 0, 0, 0));

        if (startTime < workStart) {
            return workStart;
        }
        if (startTime >= workEnd) {
            Date nextDay = RI_Utils.getNextWorkingDay(startTime.date()).date();
            return DateTime.newInstance(nextDay, Time.newInstance(9, 0, 0, 0));
        }
        return startTime;
    }

    /**
     * @description Calculate SLA for 5PM tasks
     * @param startTime Start time for calculation
     * @return DateTime SLA due date
     */
    private static DateTime calculateFivePMSLA(DateTime startTime) {
        DateTime threePM = DateTime.newInstance(startTime.date(), Time.newInstance(15, 0, 0, 0));

        if (startTime < threePM) {
            return DateTime.newInstance(startTime.date(), Time.newInstance(17, 0, 0, 0));
        }

        Date nextDay = RI_Utils.getNextWorkingDay(startTime.date()).date();
        return DateTime.newInstance(nextDay, Time.newInstance(17, 0, 0, 0));
    }

    /**
     * @description Calculate SLA for standard tasks
     * @param startTime Start time for calculation
     * @param slaHours Number of SLA hours
     * @return DateTime SLA due date
     */
    private static DateTime calculateStandardSLA(DateTime startTime, Decimal slaHours) {
        Long remainingMinutes = Math.round(slaHours * 60);
        DateTime currentTime = startTime;

        while (remainingMinutes > 0) {
            Integer minutesLeft = (17 * 60) - (currentTime.hour() * 60 + currentTime.minute());

            if (minutesLeft >= remainingMinutes) {
                currentTime = currentTime.addMinutes(remainingMinutes.intValue());
                remainingMinutes = 0;
            } else {
                remainingMinutes -= minutesLeft;
                Date nextDay = RI_Utils.getNextWorkingDay(currentTime.date()).date();
                currentTime = DateTime.newInstance(nextDay, Time.newInstance(9, 0, 0, 0));
            }
        }

        if (RI_Utils.isWeekend(currentTime.date())) {
            currentTime = DateTime.newInstance(
                RI_Utils.getNextWorkingDay(currentTime.date()).date(),
                currentTime.time()
            );
        }

        return currentTime;
    }

    /**
     * @description Calculate Activity Date for 5PM tasks based on 3PM cutoff
     * @param startTime Start time for calculation (already adjusted to working hours)
     * @return Date Activity Date for 5PM tasks
     */
    private static Date calculateActivityDate(DateTime startTime) {
        DateTime threePM = DateTime.newInstance(startTime.date(), Time.newInstance(15, 0, 0, 0));

        if (startTime < threePM) {
            return startTime.date();
        }

        Date nextWorkingDay = RI_Utils.getNextWorkingDay(startTime.date()).date();
        return nextWorkingDay;
    }

    /**
     * @description Batch update SLA1 for tasks (legacy method for backward compatibility)
     * @param taskToIterate List of Task records to update
     */
    /*public static void batchUpdateSLA1ForTask(List<Task> taskToIterate) {
        for (Task task : taskToIterate) {
            if (shouldUpdateSLA(task, null)) {
                updateTaskSLA(task, null);
            }
        }
    }
*/
}
