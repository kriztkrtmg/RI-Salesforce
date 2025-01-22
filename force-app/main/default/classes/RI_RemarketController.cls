public with sharing class RI_RemarketController {

    private static final String REMARKET_REQUEST_RECORD_TYPE = 'Remarket_Request_Task';
    @AuraEnabled
    public static Id createRemarketingShell(String policyId) {
        if (String.isBlank(policyId)) {
            throw new AuraHandledException('Policy ID is required.');
        }

        try {
            // Call the package-exposed method to create the renewal shell
            return(VRNA.customClone.cloneRemarketPolicy(policyId));

        } catch (Exception e) {
            throw new AuraHandledException('Error creating remarketing shell: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void createTaskForPolicy(String policyId, String comments, String remarketingSpecialistId) {
        if (String.isBlank(policyId)) {
            throw new AuraHandledException('Policy ID is required.');
        }

        try {

            // Check if the policy is in "Renewal" status
            VRNA__Policy__c policy = [
                SELECT Id, Name, VRNA__Status__c 
                FROM VRNA__Policy__c 
                WHERE Id = :policyId
                LIMIT 1
            ];

            if (policy.VRNA__Status__c == 'Renewal') {
                return;
            }

            List<Task> existingTasks = [
                SELECT Id 
                FROM Task 
                WHERE WhatId = :policyId
                AND Subject LIKE 'Remarket Request%'
                LIMIT 1
            ];

            if (!existingTasks.isEmpty()) {
                // If a task already exists, return its ID instead of creating a new one
                return;
            }

            // Retrieve the policy name from VRNA__Policy__c
            String policyName = [SELECT Name FROM VRNA__Policy__c WHERE Id = :policyId LIMIT 1].Name;

            Task remarketTask = new Task();
            remarketTask.RecordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get(REMARKET_REQUEST_RECORD_TYPE).getRecordTypeId();
            remarketTask.WhatId = policyId; // Link the task to the policy
            remarketTask.Subject =  'Remarket Request - ' + policyName;
            remarketTask.Description = comments;
            remarketTask.Priority = 'High';
            remarketTask.ActivityDate =  getDueDate(Date.today());
            remarketTask.Status = 'Not Started';
            remarketTask.Type = 'Remarket Request';
            remarketTask.OwnerId =  remarketingSpecialistId;// Set the default status

            insert remarketTask;

        } catch (Exception e) {
            throw new AuraHandledException('Error creating task: ' + e.getMessage());
        }
    }

    private static Date getDueDate(Date dateValue) {
		if (dateValue.toStartOfWeek().addDays(6) == dateValue) {
			return dateValue.addDays(2);
		} else if (dateValue.toStartOfWeek() == dateValue) {
			return dateValue.addDays(1);
		}
		return dateValue;
	}

}
