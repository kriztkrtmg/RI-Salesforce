/**
 * @description       : 
 * @author            : Suman M
 * @group             : 
 * @last modified on  : 10-04-2024
**/
@SuppressWarnings( 'PMD.CognitiveComplexity, PMD.ApexCRUDViolation' )
public with sharing class RI_Task{
    private static final String PARTNER_PREFIX = Schema.SObjectType.Partner__c.getKeyPrefix();
    public static final Id IN_PERSON_MEETING = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('In_Person_Meeting').getRecordTypeId();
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
        'Renewal'
    };
    private static final Set<String> MANUAL_TASKS_2 = new Set<String>{
        'Change Request'
    };
    private static final Set<String> MANUAL_TASKS_5PM = new Set<String>{
        'Billing',
        'Cancellation',
        'Certificates',
        'Mortgagee Change',
        'Policy Related Query'
    };
    private static final Set<String> QUICK_SERVICE_TASKS_8 = new Set<String>{
        'Carrier Underwriting Memos',
        'Claim',
        'Remarket Request'
    };
    private static final Set<String> QUICK_SERVICE_TASKS_2 = new Set<String>{
        'Change Request'
    };
    private static final Set<String> QUICK_SERVICE_TASKS_5PM = new Set<String>{
        'Billing Inquiry',
        'Cancellation',
        'Certificates',
        'Mortgagee Change',
        'Policy Related Query',
        'Renewal Query'
    };
    private List<Task> newList;
    private Map<Id, Task> oldMap;
    public RI_Task(List<Task> newList, Map<Id, Task> oldMap){
        this.newList = newList;
        this.oldMap = oldMap;
    }

    public void execute(){
        if (Trigger.isAfter){
            if (Trigger.isInsert){
                updatePartnerOnTaskInsertOrDelete(this.newList);
                updateSLA1ForTask(this.newList, null);
            } else if (Trigger.isUpdate){
                updatePartnerOnTaskUpdate();
            }
            //  else if (Trigger.isDelete){
            //     updatePartnerOnTaskInsertOrDelete(this.oldMap.values());
            // }
        }
        if (Trigger.isBefore){
            if (Trigger.isUpdate){
                updateSLA1ForTask(this.newList, this.oldMap);
            }
        }
    }

    /**
     * Finds if any task status has been marked completed, then update the respective partner with the latest visit date and outcome
     */
    public void updatePartnerOnTaskInsertOrDelete(List<Task> taskToIterate){
        Set<Id> partnersToUpdate = new Set<Id>();

        for (Task task : taskToIterate){
            if (whatIdIsPartner(task.WhatId) && task.RecordTypeId == IN_PERSON_MEETING && task.Status == 'Completed'){
                partnersToUpdate.add(task.WhatId);
            }
        }

        if (!partnersToUpdate.isEmpty()){
            updatePartnerWithLatestVisit(partnersToUpdate);
        }
    }

    /**
     * Finds if any task has been updated to completed, then update the respective partner with the latest visit date and outcome
     */
    public void updatePartnerOnTaskUpdate(){
        Map<Id, Task> newMap = new Map<Id, Task>(this.newList);

        Set<Id> partnersToUpdate = new Set<Id>();

        try{
            for (Task task : newList){
                Boolean isRecentlyCompleted = task.Status == 'Completed';
                if (whatIdIsPartner(task.WhatId) && task.RecordTypeId == IN_PERSON_MEETING && isRecentlyCompleted){
                    partnersToUpdate.add(task.WhatId);
                }
            }
            if (!partnersToUpdate.isEmpty()){
                updatePartnerWithLatestVisit(partnersToUpdate);
            }
        } catch (Exception e){
            Logger.info(e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * Gets all visit tasks that are completed, and updates it on partner object
     */
    private void updatePartnerWithLatestVisit(Set<Id> partnerIds){
        List<Partner__c> partnersToUpdate = [SELECT Id, Name
                                             FROM Partner__c
                                             WHERE Id IN:partnerIds];

        Map<Id, Task> latestVisitTasks = new Map<Id, Task>();

        List<Task> visitTasks = [SELECT Id, WhatId, Subject, Visit_Meeting_Date__c, Outcome__c
                                 FROM Task
                                 WHERE WhatId IN:partnerIds AND RecordTypeId = :IN_PERSON_MEETING AND Status = 'Completed'
                                 ORDER BY WhatId, Visit_Meeting_Date__c DESC];

        for (Task task : visitTasks){
            if (!latestVisitTasks.containsKey(task.WhatId)){
                latestVisitTasks.put(task.WhatId, task);
            }
        }

        for (Partner__c partner : partnersToUpdate){
            Task latestVisitTask = latestVisitTasks.get(partner.Id);

            if (latestVisitTask != null){
                partner.Last_Visited_Date__c = latestVisitTask.Visit_Meeting_Date__c;
                partner.Last_Visit_Outcome__c = latestVisitTask.Outcome__c;
            }
        }

        update partnersToUpdate;
    }

    private Boolean whatIdIsPartner(String whatId){
        return (String.isNotEmpty(whatId) && whatId.startsWith(PARTNER_PREFIX));
    }

    /**
     * Updates tasks with calculated SLA due dates.
     *
     * @param tasksToIterate List of tasks to update
     * @param oldTasks Map of old tasks for comparison
     */
    private void updateSLA1ForTask(List<Task> taskToIterate, Map<Id, Task> oldTasks){
        List<Task> tasksToSave = new List<Task>();
        for (Task task : taskToIterate){
            if (task.Service_Request_Type__c == null && task.type == null) {
                continue;
            }
            String taskType = task.Type != null ? task.Type.trim() : '';
            String srType = task.Service_Request_Type__c != null ? task.Service_Request_Type__c.trim() : '';
            
            DateTime slaDueDate;
            Boolean slaCalculated = false;

            if (oldTasks != null && 
                    (task.Type == oldTasks.get(task.Id).type) && 
                    (task.Service_Request_Type__c == oldTasks.get(task.Id).Service_Request_Type__c)){
                    continue;
            }

            if(MANUAL_TASKS_16.contains(taskType)){
                slaDueDate = calculateTaskSL1(task.Created_Date_Time__c, 16, false);
                slaCalculated = true;
            }
            else if(MANUAL_TASKS_8.contains(taskType) || QUICK_SERVICE_TASKS_8.contains(srType)){
                slaDueDate = calculateTaskSL1(task.Created_Date_Time__c, 8, false);
                slaCalculated = true;
            }
            else if(MANUAL_TASKS_2.contains(taskType) || QUICK_SERVICE_TASKS_2.contains(srType)){
                slaDueDate = calculateTaskSL1(task.Created_Date_Time__c, 2, false);
                slaCalculated = true;
            }
            else if(MANUAL_TASKS_5PM.contains(taskType) || QUICK_SERVICE_TASKS_5PM.contains(srType)){
                slaDueDate = calculateTaskSL1(task.Created_Date_Time__c, 0 , true);
                slaCalculated = true;
            }
            //After Insert for a Task with an SLA
            if(slaCalculated && oldTasks == null){
                Task taskToUpdate = new Task(Id = task.Id);
                taskToUpdate.SLA_1__c = slaDueDate;
                tasksToSave.add(taskToUpdate);
               }
            //Before Update for a Task with an SLA
            else if(slaCalculated && oldTasks != null){
                task.SLA_1__c = slaDueDate;
            } 
            //Before Update for a Task without an SLA
            else if (!slaCalculated && oldTasks != null && oldTasks.get(task.Id).SLA_1__c != null){
                task.SLA_1__c = null;
            }
            //Nothing to do in After Insert for a task without an SLA
        }
        if(!tasksToSave.isEmpty() && oldTasks == null){
            update tasksToSave;
        }
    }

    /**
     * Calculates the SLA due time.
     *
     * @param startDateTime creation time of the task
     * @param slaHours SLA hours for the particular task
     * @param isFivePMTask boolean identifier for the sepcial 5PM SLA task
     */
    public static DateTime calculateTaskSL1(DateTime startDateTime, Decimal slaHours, Boolean isFivePMTask) {
        // Define working hours: 9 AM to 5 PM
        Integer workDayStartHour = 9;
        Integer workDayEndHour = 17;

        // If startDateTime is before working hours, set to start of working day
        if (startDateTime.hourGmt() < workDayStartHour) {
            startDateTime = DateTime.newInstanceGmt(
                startDateTime.date(), 
                Time.newInstance(workDayStartHour, 0, 0, 0)
            );
        }
 
        // If startDateTime is after working hours, set to next working day's start
        if (startDateTime.hourGmt() >= workDayEndHour) {
            Date nextWorkingDay = RI_Utils.getNextWorkingDay(startDateTime.date()).date();
            startDateTime = DateTime.newInstanceGmt(
                nextWorkingDay, 
                Time.newInstance(workDayStartHour, 0, 0, 0)
            );
        }
    
        DateTime slaDueDateLocal;
    
        if (isFivePMTask) {
            // Handle 5 PM tasks
            if (startDateTime.hourGmt() < 15) {
                // Before 3 PM, due today at 5 PM
                slaDueDateLocal = DateTime.newInstanceGmt(
                    startDateTime.date(), 
                    Time.newInstance(17, 0, 0, 0)
                );
            } else {
                // At or after 3 PM, due next working day at 5 PM
                Date nextWorkingDay = RI_Utils.getNextWorkingDay(startDateTime.date()).date();
                slaDueDateLocal = DateTime.newInstanceGmt(
                    nextWorkingDay, 
                    Time.newInstance(17, 0, 0, 0)
                );
            }
        } else {
            // Initialize remaining SLA time in minutes
            Long remainingMinutes = Math.round(slaHours * 60);
            DateTime currentDateTime = startDateTime;
    
            while (remainingMinutes > 0) {
                // Calculate minutes left in the current working day
                Integer minutesUntilEndOfDay = (workDayEndHour * 60) - (currentDateTime.hourGmt() * 60 + currentDateTime.minuteGmt());
    
                if (minutesUntilEndOfDay >= remainingMinutes) {
                    // SLA will be completed in the current day
                    currentDateTime = currentDateTime.addMinutes(remainingMinutes.intValue());
                    remainingMinutes = 0;
                } else {
                    // Use up the rest of the day and move to next working day
                    currentDateTime = currentDateTime.addMinutes(minutesUntilEndOfDay);
                    remainingMinutes -= minutesUntilEndOfDay;
    
                    // Move to the next working day at the start hour
                    Date nextWorkingDay = RI_Utils.getNextWorkingDay(currentDateTime.date()).date();
                    currentDateTime = DateTime.newInstanceGmt(
                        nextWorkingDay, 
                        Time.newInstance(workDayStartHour, 0, 0, 0)
                    );
                }
            }
            if (RI_Utils.isWeekend(currentDateTime.date())){
                currentDateTime = DateTime.newInstanceGmt(
                    RI_Utils.getNextWorkingDay(currentDateTime.date()).date(), 
                    currentDateTime.time()
                    );
            }
            slaDueDateLocal = currentDateTime;
        }
        return slaDueDateLocal;
    }
    
}