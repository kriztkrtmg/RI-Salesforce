public without sharing class RI_TaskSaveCancellation implements Schedulable {

    public void execute(SchedulableContext sc) {
        processTasksWithPolicyDetails();
    }
    public static void processTasksWithPolicyDetails() {
        List<Task> tasks = getTasksToProcess();
        if (tasks.isEmpty()) {
            System.debug('No tasks found for processing.');
            return;
        }

        Set<Id> policyIds = extractPolicyIds(tasks);
        Map<Id, VRNA__Policy__c> policyMap = getPolicyDetails(policyIds);
        List<Task> tasksToUpdate = getTasksForReassignment(tasks, policyMap);
        updateReassignedTasks(tasksToUpdate);
    }
    public static List<Task> getTasksToProcess() {
        return [
            SELECT Id, OwnerId, WhatId, Assignee_Change_Date__c, Status
            FROM Task
            WHERE RecordType.DeveloperName = 'Save_Cancellation' 
                AND Status != 'Completed'
                AND WhatId IN (
                    SELECT Id FROM VRNA__Policy__c 
                    WHERE VRNA__Branch__c = 'Platform' 
                    AND VRNA__Department__c = 'Personal'
                    AND VRNA__House__c = false 
                    AND VRNA__Initial_Premium_Amount__c >= 5000
                )
        ];
    }
    public static Set<Id> extractPolicyIds(List<Task> tasks) {
        Set<Id> policyIds = new Set<Id>();
        for (Task task : tasks) {
            if (task.WhatId != null) {
                policyIds.add(task.WhatId);
            }
        }
        return policyIds;
    }
    public static Map<Id, VRNA__Policy__c> getPolicyDetails(Set<Id> policyIds) {
        if (policyIds.isEmpty()) {
            return new Map<Id, VRNA__Policy__c>();
        }
        
        return new Map<Id, VRNA__Policy__c>([
            SELECT Id, VRNA__Primary_Producer__c, VRNA__Account_Manager__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds
        ]);
    }
    public static Date getNextWorkingDate(Date startDate, Integer daysToAdd) {
        if (daysToAdd < 0)
        {
            return startDate;
        }
        Integer daysAdded = 0;
        while (daysAdded < daysToAdd) {
            startDate = startDate.addDays(1);
            Datetime dt = Datetime.newInstance(startDate.year(), startDate.month(), startDate.day());
            String dayOfWeek = dt.format('E');
            if (dayOfWeek != 'Sat' && dayOfWeek != 'Sun') {
                daysAdded++;
            }
        }
        return startDate;
    }
    public static List<Task> getTasksForReassignment(List<Task> tasks, Map<Id, VRNA__Policy__c> policyMap) {
        List<Task> tasksToUpdate = new List<Task>();
        Date today = Date.today();
        for (Task task : tasks) {
            if (policyMap.containsKey(task.WhatId)) {
                VRNA__Policy__c policy = policyMap.get(task.WhatId);
                
                if (policy != null && task.OwnerId == policy.VRNA__Primary_Producer__c) {
                    Date assigneeChangeDate = task.Assignee_Change_Date__c.date();
                    Date reassignmentDate = getNextWorkingDate(assigneeChangeDate, 3);
                    
                    if (today >= reassignmentDate && task.Status != 'Completed') {
                        task.OwnerId = policy.VRNA__Account_Manager__c;
                        tasksToUpdate.add(task);
                    }
                }
            }
        }
        return tasksToUpdate;
    }
    public static void updateReassignedTasks(List<Task> tasksToUpdate) {
        if (!tasksToUpdate.isEmpty()) {
            try {
                update tasksToUpdate;
            } catch (Exception e) {
                System.debug('Error updating tasks: ' + e.getMessage());
            }
        } else {
            System.debug('No tasks required reassignment.');
        }
    }
}