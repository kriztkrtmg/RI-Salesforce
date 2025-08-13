/**
 * @description       : Calculator class for Task SLA calculations.
 * @author            : Kishan
 * @group             : Task Trigger Services
 * @last modified on  : 08-05-2025
 * @last modified by  : Kishan
 **/

public with sharing class TFS_SLACalculator {
    
    /**
     * @description Calculate SLA date based on task type and service request type
     * @param taskType Task type
     * @param srType Service request type
     * @param startTime Start time for calculation
     * @return DateTime SLA due date or null if no SLA applies
     */
    public static DateTime calculateSLADate(String taskType, String srType, DateTime startTime) {
        // Check manual task configurations first
        Integer manualHours = TFS_SLAConfiguration.getManualTaskHours(taskType);
        if (manualHours != null) {
            return calculateTaskSL1(startTime, manualHours, false);
        }
        
        if (TFS_SLAConfiguration.isManual5PMTask(taskType)) {
            return calculateTaskSL1(startTime, 0, true);
        }
        
        // Check service task configurations
        Integer serviceHours = TFS_SLAConfiguration.getServiceTaskHours(srType);
        if (serviceHours != null) {
            return calculateTaskSL1(startTime, serviceHours, false);
        }
        
        if (TFS_SLAConfiguration.isService5PMTask(srType)) {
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
        DateTime adjustedStart = TFS_WorkingHoursUtility.adjustToWorkingHours(startDateTime);

        if (isFivePMTask) {
            return TFS_WorkingHoursUtility.calculateFivePMSLA(adjustedStart);
        }

        return TFS_WorkingHoursUtility.calculateStandardSLA(adjustedStart, slaHours);
    }

    /**
     * @description Get start time for SLA calculation
     * @param task Task record
     * @param oldTasksMap Map of old Task records by Id
     * @return DateTime Start time for SLA calculation
     */
    public static DateTime getStartTime(Task task, Map<Id, SObject> oldTasksMap) {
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
     * @description Calculate Activity Date for service 5PM tasks
     * @param task Task record
     * @param oldTasksMap Map of old Task records by Id
     * @return Date Activity Date or null if not applicable
     */
    public static Date calculateActivityDateForTask(Task task, Map<Id, SObject> oldTasksMap) {
        String srType = task.Service_Request_Type__c != null ? task.Service_Request_Type__c.trim() : '';
        
        if (!TFS_SLAConfiguration.isService5PMTask(srType)) {
            return null;
        }
        
        // Use creation time for Activity Date calculation with working hours adjustment
        DateTime creationTime = task.CreatedDate != null ? task.CreatedDate : 
                              (oldTasksMap != null && oldTasksMap.get(task.Id) != null ? 
                               ((Task) oldTasksMap.get(task.Id)).CreatedDate : System.now());
        
        // Apply working hours adjustment
        DateTime adjustedCreationTime = TFS_WorkingHoursUtility.adjustToWorkingHours(creationTime);
        return TFS_WorkingHoursUtility.calculateActivityDate(adjustedCreationTime);
    }
} 