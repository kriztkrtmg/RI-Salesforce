/**
 * @description       : 
 * @author            : Suman M
 * @group             : 
 * @last modified on  : 05-23-2025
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
        'Renewal',
        'Non Renewal'
    };
    private static final Set<String> MANUAL_TASKS_2 = new Set<String>{
        'Change Request'
    };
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
    private static final Set<String> QUICK_SERVICE_TASKS_2 = new Set<String>{
        'Change Request'
    };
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

    private static final Set<String> QUICK_SERVICE_TASKS_24 = new Set<String>{
        'Inspection Related'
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
                updateFollowUpTaskDueDate(this.newList, null);
            } else if (Trigger.isUpdate){
                updatePartnerOnTaskUpdate();
                updateCancellationTaskStatus(this.newLIst, this.oldMap);

            }
            //  else if (Trigger.isDelete){
            //     updatePartnerOnTaskInsertOrDelete(this.oldMap.values());
            // }
        }
        if (Trigger.isBefore){
            if (Trigger.isInsert){
                validateComplianceActionItems(this.newList);
                assigneeChangeDateBeforeInsert(this.newList);
                updateSLA1ForTask(this.newList, null);
            } else if (Trigger.isUpdate){
                updateSLA1ForTask(this.newList, this.oldMap);
                validateComplianceActionItems(this.newList);
                assigneeChangeDateBeforeUpdate(this.newList, this.oldMap);
                updateFollowUpTaskDueDate(this.newList, this.oldMap);
            }
        }
    }

    public void validateComplianceActionItems(List<Task> taskRecords) {
        for (Task taskRecord : taskRecords) {
            if (String.isNotBlank(taskRecord.Applicable_Items_List__c) && 
                String.isNotBlank(taskRecord.Inapplicable_Items_List__c)) {
                
                // Convert multi-select picklists into sets
                Set<String> applicableItems = new Set<String>(taskRecord.Applicable_Items_List__c.split(';'));
                Set<String> inapplicableItems = new Set<String>(taskRecord.Inapplicable_Items_List__c.split(';'));
                
                // Check for overlap
                applicableItems.retainAll(inapplicableItems);
                
                if (!applicableItems.isEmpty()) {
                    taskRecord.addError('The same compliance action item cannot be selected as both applicable and inapplicable. Overlap: ' + 
                                        String.join(new List<String>(applicableItems), ', '));
                }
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
 * Updates the Cancellation_Task_Status__c field on related VRNA__Policy__c records
 * when a Task of type 'Save Cancellation' has its Status changed from 'Not Started'.
 *
 * This method is intended to be called from a trigger's after update context.
 * 
 * @param newList The list of Task records after update.
 * @param oldMap  A map of Task Ids to their previous state (before update).
 */
    public void updateCancellationTaskStatus(List<Task> newList, Map<Id, Task> oldMap) {
        // Store IDs of policies related to updated tasks that meet the criteria
        Set<Id> policyIdsToUpdate = new Set<Id>();

        // Iterate over updated tasks
        for (Task task : newList) {
            Task oldTask = oldMap.get(task.Id);

            // Check if task is of type 'Save Cancellation' and status has changed from 'Not Started'
            Boolean isCancellationType = task.Type == 'Save Cancellation';
            Boolean statusChangedFromNotStarted = oldTask.Status == 'Not Started' && task.Status != 'Not Started';

            if (isCancellationType && statusChangedFromNotStarted) {
                policyIdsToUpdate.add(task.WhatId);
            }
        }

        // If any related policies need updates, query and update them
        if (!policyIdsToUpdate.isEmpty()) {
            List<VRNA__Policy__c> policiesToUpdate = [
                SELECT Id, Cancellation_Task_Status__c
                FROM VRNA__Policy__c
                WHERE Id IN :policyIdsToUpdate
            ];

            // Set the status to 'In Progress'
            for (VRNA__Policy__c policy : policiesToUpdate) {
                policy.Cancellation_Task_Status__c = 'In Progress';
            }

            // Attempt to update the policies and handle any exceptions gracefully
            try {
                update policiesToUpdate;
            } catch (Exception e) {
                Logger.info('Error updating policies Cancellation_Task_Status__c: ' + e.getMessage());
                Logger.saveLog();
            }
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

            // Use CreatedDate if available (for existing tasks), otherwise use System.now()
            DateTime slaStartDateTime;
            if (task.CreatedDate != null) {
                slaStartDateTime = task.CreatedDate;
            } else if (oldTasks != null && oldTasks.get(task.Id) != null) {
                slaStartDateTime = oldTasks.get(task.Id).CreatedDate;
            } else {
                slaStartDateTime = System.now();
            }

            if(MANUAL_TASKS_16.contains(taskType)){
                slaDueDate = calculateTaskSL1(slaStartDateTime, 16, false);
                slaCalculated = true;
            }
            else if(MANUAL_TASKS_8.contains(taskType) || QUICK_SERVICE_TASKS_8.contains(srType)){
                slaDueDate = calculateTaskSL1(slaStartDateTime, 8, false);
                slaCalculated = true;
            }
            else if(MANUAL_TASKS_2.contains(taskType) || QUICK_SERVICE_TASKS_2.contains(srType)){
                slaDueDate = calculateTaskSL1(slaStartDateTime, 2, false);
                slaCalculated = true;
            }
            else if(MANUAL_TASKS_5PM.contains(taskType) || QUICK_SERVICE_TASKS_5PM.contains(srType)){
                slaDueDate = calculateTaskSL1(slaStartDateTime, 0, true);
                slaCalculated = true;
            }
            else if(QUICK_SERVICE_TASKS_24.contains(srType)){
                slaDueDate = calculateTaskSL1(slaStartDateTime, 24, false);
                slaCalculated = true;
            }
            //After Insert for a Task with an SLA
            if(slaCalculated){
                task.SLA_1__c = slaDueDate;
            } 
            //Before Update for a Task without an SLA
            else if (!slaCalculated && oldTasks != null && oldTasks.get(task.Id).SLA_1__c != null){
                task.SLA_1__c = null;
            }
            //Nothing to do in After Insert for a task without an SLA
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
        // Fetch user's time zone
        TimeZone userTimeZone = UserInfo.getTimeZone();
        Integer offsetMinutes = userTimeZone.getOffset(startDateTime) / (60 *1000);


        // Define working hours: 9 AM to 5 PM in user's time zone and get the offsets
        Integer workDayStartHour = 9;
        Integer workDayEndHour = 17;
        Integer workDay3PMHOur = 15;

        // Convert startDateTime to user's time zone
        DateTime userStartDateTime = startDateTime;

        // Define working hours        
        DateTime workStart = DateTime.newInstance(
            userStartDateTime.date(), 
            Time.newInstance(workDayStartHour, 0, 0, 0)
        );

        DateTime workEnd = DateTime.newInstance(
            userStartDateTime.date(), 
            Time.newInstance(workDayEndHour, 0, 0, 0)
        );

        DateTime work3PM = DateTime.newInstance(
            userStartDateTime.date(), 
            Time.newInstance(workDay3PMHOur, 0, 0, 0)
        );

        // If userStartDateTime is before working hours, set to start of working day
        if (userStartDateTime < workStart) {
            userStartDateTime = DateTime.newInstance(
                userStartDateTime.date(), 
                Time.newInstance(workDayStartHour, 0, 0, 0)
            );
        }
         // If userStartDateTime is after working hours, set to next working day's start
        if (userStartDateTime >= workEnd) {
            Date nextWorkingDay = RI_Utils.getNextWorkingDay(userStartDateTime.date()).date();
            userStartDateTime = DateTime.newInstance(
                nextWorkingDay, 
                Time.newInstance(workDayStartHour, 0, 0, 0)
            );
        }
    
        DateTime slaDueDateLocal;
    
        if (isFivePMTask) {
            // Handle 5 PM tasks
            if (userStartDateTime < work3PM) {
                // Before 3 PM, due today at 5 PM
                slaDueDateLocal = DateTime.newInstance(
                    userStartDateTime.date(), 
                    Time.newInstance(17, 0, 0, 0)
                );
            } else {
                // At or after 3 PM, due next working day at 5 PM
                Date nextWorkingDay = RI_Utils.getNextWorkingDay(userStartDateTime.date()).date();
                slaDueDateLocal = DateTime.newInstance(
                    nextWorkingDay, 
                    Time.newInstance(17, 0, 0, 0)
                );
            }
        } else {
            // Initialize remaining SLA time in minutes
            Long remainingMinutes = Math.round(slaHours * 60);
            DateTime currentDateTime = userStartDateTime;
    
            while (remainingMinutes > 0) {
                // Calculate minutes left in the current working day
                Integer minutesUntilEndOfDay = (workDayEndHour * 60) - (currentDateTime.hour() * 60 + currentDateTime.minute());
    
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
                    currentDateTime = DateTime.newInstance(
                        nextWorkingDay, 
                        Time.newInstance(workDayStartHour, 0, 0, 0)
                    );
                }
            }
            if (RI_Utils.isWeekend(currentDateTime.date())){
                currentDateTime = DateTime.newInstance(
                    RI_Utils.getNextWorkingDay(currentDateTime.date()).date(), 
                    currentDateTime.time()
                    );
            }
            slaDueDateLocal = currentDateTime;
        } 
        return slaDueDateLocal;
    }
    
    /**
     * Update SLA1 due dates for a list of tasks
     *
     * @param taskToIterate List of tasks for which SLA1 needs to be updated.
     */
    public void batchUpdateSLA1ForTask(List<Task> taskToIterate) {
        updateSLA1ForTask(taskToIterate, null);
    }
        /** 
* Update Assignee Change date for a list of new task
* @param taskToIterate List of tasks for which  Assignee Change date needs to be updated.
*/  
    private void assigneeChangeDateBeforeInsert(List<Task> newTasks) {
        for (Task newTask : newTasks) {
            if (newTask.OwnerId != null) {
                newTask.Assignee_Change_Date__c = DateTime.now();
            }
        }
    }
    /**
*Update Assignee Change date after ownerId is changed in list of task
*  @param newTasks List of tasks to update
*  @param oldTaskMap Map of old tasks for comparison
*/
    private void assigneeChangeDateBeforeUpdate(List<Task> newTasks, Map<Id,Task> oldTaskMap) {
        List<Task> tasksToUpdate = new List<Task>();
        for(Task newTask : newTasks) {
            Task oldTask = oldTaskMap.get(newTask.Id);
            if (newTask.OwnerId != oldTask.OwnerId) {
                newTask.Assignee_Change_Date__c = DateTime.now();
                tasksToUpdate.add(newTask);
                
            }
        }
    }
    
    /**
     * Updates the Follow_Up_Task_Due_Date__c field on related VRNA__Policy__c records
     * when a Task of recordType 'Follow_Up' has its ActivityDate changed.
     *
     * @param newTasks The list of Task records to process.
     * @param oldTaskMap Map of old tasks for comparison (null for insert)
     */
    private void updateFollowUpTaskDueDate(List<Task> newTasks, Map<Id, Task> oldTaskMap) {
        String followUpTaskRecordTypeId = RI_Utils.getRecordTypeIdByDevName('Task', 'Follow_Up');
        String policyPrefix = Schema.SObjectType.VRNA__Policy__c.getKeyPrefix();
        
        // Create a map of policy ID to task
        Map<Id, Task> policyIdToTaskMap = new Map<Id, Task>();
        
        // First, identify tasks that need processing
        for (Task newTask : newTasks) {
            // For insert, check all Follow_Up tasks
            if (newTask.RecordTypeId == followUpTaskRecordTypeId && newTask.WhatId != null &&
                String.valueOf(newTask.WhatId).startsWith(policyPrefix)) {
                // Check if this is an update and the ActivityDate has changed
                // or if this is an insert (oldTaskMap is null)
                boolean shouldProcessTask = oldTaskMap == null || 
                                           newTask.ActivityDate != oldTaskMap.get(newTask.Id).ActivityDate;
                
                if (shouldProcessTask) {
                    policyIdToTaskMap.put(newTask.WhatId, newTask);
                }
            }
        }
        
        // If any policies need updates, query and update them
        if (!policyIdToTaskMap.isEmpty()) {
            // Query policies
            List<VRNA__Policy__c> policies = [
                SELECT Id, Follow_Up_Task_Due_Date__c, Follow_Up_Task_Id__c
                FROM VRNA__Policy__c
                WHERE Id IN :policyIdToTaskMap.keySet()
            ];
            
            // Update policies in a separate loop
            List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
            for (VRNA__Policy__c policy : policies) {
                Task task = policyIdToTaskMap.get(policy.Id);
                policy.Follow_Up_Task_Due_Date__c = task.ActivityDate;
                
                // Also update the Task ID on the policy
                // If it's an insert (oldTaskMap is null) or the task ID has changed
                if (oldTaskMap == null || policy.Follow_Up_Task_Id__c != task.Id) {
                    policy.Follow_Up_Task_Id__c = task.Id;
                }
                
                policiesToUpdate.add(policy);
            }
            
            try {
                if (!policiesToUpdate.isEmpty()) {
                    update policiesToUpdate;
                }
            } catch (Exception e) {
                Logger.info('Error updating policies Follow_Up_Task_Due_Date__c: ' + e.getMessage());
                Logger.saveLog();
            }
        }
    }
}