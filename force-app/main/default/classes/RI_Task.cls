public with sharing class RI_Task{
    private static final String PARTNER_PREFIX = Schema.SObjectType.Partner__c.getKeyPrefix();
    public static final Id IN_PERSON_MEETING = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('In_Person_Meeting').getRecordTypeId();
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
            } else if (Trigger.isUpdate){
                updatePartnerOnTaskUpdate();
            }
            //  else if (Trigger.isDelete){
            //     updatePartnerOnTaskInsertOrDelete(this.oldMap.values());
            // }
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

}