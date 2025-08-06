/**
 * @description Helper class for Task SLA calculations and management
 * @author      : Assistant
 * @group       : Task Management
 * @last modified on : 05-28-2025
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_TaskSLAHelper {
    
    private static final Set<String> MANUAL_TASKS_16 = new Set<String>{
        'Cross-sell',
        'Document Collection',
        'Internal Audit',
        'Premium Audit',
        'Win Back'
    };
    
    private static final Set<String> MANUAL_TASKS_8 = new Set<String>{
        'Carrier Notifications',
        'Claim',
        'Loss Runs',
        'Remarket Request',
        'Renewal',
        'Non Renewal'
    };
    
    private static final Set<String> MANUAL_TASKS_2 = new Set<String>{ 'Change Request' };
    
    private static final Set<String> MANUAL_TASKS_5PM = new Set<String>{
        'Billing',
        'Cancellation',
        'Certificates',
        'Mortgagee Change',
        'Policy Related Query',
        'Policy Payment Inquiry',
        'Save Cancellation'
    };
    
    private static final Set<String> QUICK_SERVICE_TASKS_8 = new Set<String>{
        'Carrier Underwriting Memos',
        'Claim',
        'Remarket Request'
    };
    
    private static final Set<String> QUICK_SERVICE_TASKS_2 = new Set<String>{ 'Change Request' };
    
    private static final Set<String> QUICK_SERVICE_TASKS_5PM = new Set<String>{
        'Billing Inquiry',
        'Cancellation',
        'Certificates',
        'Mortgagee Change',
        'Policy Related Query',
        'Policy Payment Inquiry',
        'Renewal Query',
        'ID Cards / Proof of Insurance',
        'New Policy Inquiry',
        'General Inquiry'
    };
    
    private static final Set<String> QUICK_SERVICE_TASKS_24 = new Set<String>{ 'Inspection Related' };
    
    /**
     * @description Updates tasks with calculated SLA due dates
     * @param tasksToIterate List of tasks to update
     * @param oldTasks Map of old tasks for comparison
     */
    public static void updateSLA1ForTasks(List<Task> tasksToIterate, Map<Id, Task> oldTasks) {
        for (Task task : tasksToIterate) {
            if (shouldSkipSLAUpdate(task, oldTasks)) {
                continue;
            }
            
            DateTime slaDueDate = calculateSLADueDate(task, oldTasks);
            if (slaDueDate != null) {
                task.SLA_1__c = slaDueDate;
            } else if (shouldClearSLA(task, oldTasks)) {
                task.SLA_1__c = null;
            }
        }
    }
    
    /**
     * @description Determines if SLA update should be skipped
     * @param task Task to check
     * @param oldTasks Map of old tasks for comparison
     * @return Boolean identifier for the special 5PM SLA task
     */
    private static Boolean shouldSkipSLAUpdate(Task task, Map<Id, Task> oldTasks) {
        if (task.Service_Request_Type__c == null && task.Type == null) {
            return true;
        }
        
        if (oldTasks != null && 
            task.Type == oldTasks.get(task.Id).Type &&
            task.Service_Request_Type__c == oldTasks.get(task.Id).Service_Request_Type__c) {
            return true;
        }
        
        return false;
    }
    
    /**
     * @description Determines if SLA should be cleared
     * @param task Task to check
     * @param oldTasks Map of old tasks for comparison
     * @return Boolean identifier for the special 5PM SLA task
     */
    private static Boolean shouldClearSLA(Task task, Map<Id, Task> oldTasks) {
        return oldTasks != null && oldTasks.get(task.Id).SLA_1__c != null;
    }
    
    /**
     * @description Calculates SLA due date based on task type and service request type
     * @param task Task to check
     * @param oldTasks Map of old tasks for comparison
     * @return DateTime identifier for the special 5PM SLA task
     */
    private static DateTime calculateSLADueDate(Task task, Map<Id, Task> oldTasks) {
        String taskType = task.Type != null ? task.Type.trim() : '';
        String srType = task.Service_Request_Type__c != null ? task.Service_Request_Type__c.trim() : '';
        DateTime slaStartDateTime = getSLAStartDateTime(task, oldTasks);
        
        if (MANUAL_TASKS_16.contains(taskType)) {
            return calculateTaskSL1(slaStartDateTime, 16, false);
        } else if (MANUAL_TASKS_8.contains(taskType) || QUICK_SERVICE_TASKS_8.contains(srType)) {
            return calculateTaskSL1(slaStartDateTime, 8, false);
        } else if (MANUAL_TASKS_2.contains(taskType) || QUICK_SERVICE_TASKS_2.contains(srType)) {
            return calculateTaskSL1(slaStartDateTime, 2, false);
        } else if (MANUAL_TASKS_5PM.contains(taskType) || QUICK_SERVICE_TASKS_5PM.contains(srType)) {
            return calculateTaskSL1(slaStartDateTime, 0, true);
        } else if (QUICK_SERVICE_TASKS_24.contains(srType)) {
            return calculateTaskSL1(slaStartDateTime, 24, false);
        }
        
        return null;
    }
    
    /**
     * @description Gets the SLA start date time
     * @param task Task to check
     * @param oldTasks Map of old tasks for comparison
     * @return DateTime identifier for the special 5PM SLA task
     */
    private static DateTime getSLAStartDateTime(Task task, Map<Id, Task> oldTasks) {
        if (task.CreatedDate != null) {
            return task.CreatedDate;
        } else if (oldTasks != null && oldTasks.get(task.Id) != null) {
            return oldTasks.get(task.Id).CreatedDate;
        } else {
            return System.now();
        }
    }
    
    /**
     * @description Calculates the SLA due time
     * @param startDateTime creation time of the task
     * @param slaHours SLA hours for the particular task
     * @param isFivePMTask boolean identifier for the special 5PM SLA task
     * @return DateTime identifier for the special 5PM SLA task
     */
    public static DateTime calculateTaskSL1(DateTime startDateTime, Decimal slaHours, Boolean isFivePMTask) {
        Integer workDayStartHour = 9;
        Integer workDayEndHour = 17;
        Integer workDay3PMHour = 15;
        
        DateTime userStartDateTime = startDateTime;
        DateTime workStart = DateTime.newInstance(userStartDateTime.date(), Time.newInstance(workDayStartHour, 0, 0, 0));
        DateTime workEnd = DateTime.newInstance(userStartDateTime.date(), Time.newInstance(workDayEndHour, 0, 0, 0));
        DateTime work3PM = DateTime.newInstance(userStartDateTime.date(), Time.newInstance(workDay3PMHour, 0, 0, 0));
        
        // Adjust start time to working hours
        userStartDateTime = adjustToWorkingHours(userStartDateTime, workStart, workEnd, workDayStartHour);
        
        if (isFivePMTask) {
            return calculateFivePMSLA(userStartDateTime, work3PM, workDayEndHour);
        } else {
            return calculateStandardSLA(userStartDateTime, slaHours, workDayStartHour, workDayEndHour);
        }
    }
    
    /**
     * @description Adjusts start time to working hours
     * @param userStartDateTime Start date time
     * @param workStart Work start date time
     * @param workEnd Work end date time
     * @param workDayStartHour Work day start hour
     * @return DateTime identifier for the special 5PM SLA task
     */
    private static DateTime adjustToWorkingHours(DateTime userStartDateTime, DateTime workStart, DateTime workEnd, Integer workDayStartHour) {
        if (userStartDateTime < workStart) {
            return DateTime.newInstance(userStartDateTime.date(), Time.newInstance(workDayStartHour, 0, 0, 0));
        }
        if (userStartDateTime >= workEnd) {
            Date nextWorkingDay = RI_Utils.getNextWorkingDay(userStartDateTime.date()).date();
            return DateTime.newInstance(nextWorkingDay, Time.newInstance(workDayStartHour, 0, 0, 0));
        }
        return userStartDateTime;
    }
    
    /**
     * @description Calculates 5PM SLA
     * @param userStartDateTime Start date time
     * @param work3PM Work 3PM date time
     * @param workDayEndHour Work day end hour
     * @return DateTime identifier for the special 5PM SLA task
     */
    private static DateTime calculateFivePMSLA(DateTime userStartDateTime, DateTime work3PM, Integer workDayEndHour) {
        if (userStartDateTime < work3PM) {
            return DateTime.newInstance(userStartDateTime.date(), Time.newInstance(workDayEndHour, 0, 0, 0));
        } else {
            Date nextWorkingDay = RI_Utils.getNextWorkingDay(userStartDateTime.date()).date();
            return DateTime.newInstance(nextWorkingDay, Time.newInstance(workDayEndHour, 0, 0, 0));
        }
    }
    
    /**
     * @description Calculates standard SLA
     * @param userStartDateTime Start date time
     * @param slaHours SLA hours
     * @param workDayStartHour Work day start hour
     * @param workDayEndHour Work day end hour
     * @return DateTime identifier for the special 5PM SLA task
     */
    private static DateTime calculateStandardSLA(DateTime userStartDateTime, Decimal slaHours, Integer workDayStartHour, Integer workDayEndHour) {
        Long remainingMinutes = Math.round(slaHours * 60);
        DateTime currentDateTime = userStartDateTime;
        
        while (remainingMinutes > 0) {
            Integer minutesUntilEndOfDay = (workDayEndHour * 60) - (currentDateTime.hour() * 60 + currentDateTime.minute());
            
            if (minutesUntilEndOfDay >= remainingMinutes) {
                currentDateTime = currentDateTime.addMinutes(remainingMinutes.intValue());
                remainingMinutes = 0;
            } else {
                currentDateTime = currentDateTime.addMinutes(minutesUntilEndOfDay);
                remainingMinutes -= minutesUntilEndOfDay;
                
                Date nextWorkingDay = RI_Utils.getNextWorkingDay(currentDateTime.date()).date();
                currentDateTime = DateTime.newInstance(nextWorkingDay, Time.newInstance(workDayStartHour, 0, 0, 0));
            }
        }
        
        if (RI_Utils.isWeekend(currentDateTime.date())) {
            currentDateTime = DateTime.newInstance(
                RI_Utils.getNextWorkingDay(currentDateTime.date()).date(),
                currentDateTime.time()
            );
        }
        
        return currentDateTime;
    }
    
    /**
     * @description Batch update SLA1 due dates for a list of tasks
     * @param tasksToIterate List of tasks for which SLA1 needs to be updated
     */
    public static void batchUpdateSLA1ForTasks(List<Task> tasksToIterate) {
        updateSLA1ForTasks(tasksToIterate, null);
    }
}