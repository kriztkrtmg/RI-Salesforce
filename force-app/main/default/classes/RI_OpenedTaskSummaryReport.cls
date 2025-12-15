/**
 * @description Schedulable class that sends weekly consolidated email reminders to users
 * with incomplete compliance-related tasks. For tasks linked to Retail agencies,
 * the branch manager (agency principal) is CC'd on the email notification.
 * @author Dilip Ale
 * @date 2025-12-09
 */
public without sharing class RI_OpenedTaskSummaryReport implements Schedulable {
    /**
     * @description Core method to send weekly consolidated email reminders to task owners
     * with their incomplete audit tasks. For Retail agency policies, branch managers are CC'd.
     */
    public static void sendWeeklyReminder() {
        // Validate CRUD permissions before querying
        if (!Schema.sObjectType.Task.isAccessible()) {
            Logger.error('Insufficient permissions to access Task records');
            return;
        }

        // Query for open tasks with specified subjects
        List<Task> openTasks = [
            SELECT Id, Subject, Status, Priority, ActivityDate, CreatedDate, OwnerId, WhatId, Owner.Name, Owner.Email
            FROM Task
            WHERE
                Status != 'Completed'
                AND Subject IN ('Action Required: Failed Policy Audit', 'Audit Requirement Task', 'Audit Request Task')
                AND OwnerId != NULL
                AND WhatId != NULL
        ];

        // Group tasks by the task owner
        Map<Id, List<Task>> userTaskMap = new Map<Id, List<Task>>();
        Set<Id> policyIds = new Set<Id>();

        // Collect all WhatIds that refer to Policy objects
        for (Task task : openTasks) {
            policyIds.add(task.WhatId); // Add the Policy Id to the set
            if (!userTaskMap.containsKey(task.OwnerId)) {
                userTaskMap.put(task.OwnerId, new List<Task>());
            }
            userTaskMap.get(task.OwnerId).add(task);
        }

        // Query for Policy details using the collected Policy Ids
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>();
        if (!policyIds.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            policyMap = new Map<Id, VRNA__Policy__c>(
                [
                    SELECT Id, VRNA__Policy_Number__c, VRNA__Account__c, VRNA__Primary_Producer__c, VRNA__Branch__c
                    FROM VRNA__Policy__c
                    WHERE Id IN :policyIds
                ]
            );
        }

        // Query for Account details using the AccountIds from Policies
        Set<Id> accountIds = new Set<Id>();
        for (VRNA__Policy__c policy : policyMap.values()) {
            accountIds.add(policy.VRNA__Account__c); // Collect AccountIds from Policy records
        }

        Map<Id, Account> accountMap = new Map<Id, Account>();
        if (!accountIds.isEmpty() && Schema.sObjectType.Account.isAccessible()) {
            accountMap = new Map<Id, Account>(
                [
                    SELECT Id, Name
                    FROM Account
                    WHERE Id IN :accountIds
                ]
            );
        }

        // Get branch manager emails for retail agencies using Producer's agency
        Map<Id, String> policyBranchManagerEmailMap = RI_BranchManagerEmailService.getBranchManagerEmailsForRetailAgencies(
            policyMap
        );

        // Send the task notifications to users
        RI_OpenedTaskSummaryReportDto dto = new RI_OpenedTaskSummaryReportDto();
        dto.userTaskMap = userTaskMap;
        dto.accountMap = accountMap;
        dto.policyMap = policyMap;
        dto.policyBranchManagerEmailMap = policyBranchManagerEmailMap;
        RI_TaskNotificationService.sendTaskNotifications(dto);
    }

    /**
     * @description Implements the execute method for Schedulable interface
     * Called by the Salesforce scheduler to send weekly audit task reminders
     * @param context The SchedulableContext provided by the scheduler
     */
    public void execute(SchedulableContext context) {
        sendWeeklyReminder(); // Call the method to process and send emails
    }
}
