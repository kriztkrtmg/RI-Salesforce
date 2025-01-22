@SuppressWarnings('PMD.CognitiveComplexity')
public without sharing class RI_OpenedTaskSummaryReport implements Schedulable {

    // Core method to send the notifications to the users
    public static void sendWeeklyReminder() {
        // Query Open Tasks with the specified subjects
        List<Task> openTasks = [
            SELECT Id, Subject, Status, Priority, ActivityDate, CreatedDate, OwnerId, WhatId, 
                   Owner.Name, Owner.Email 
            FROM Task
            WHERE Status != 'Completed'
              AND (Subject IN ('Action Required: Failed Policy Audit', 'Audit Requirement Task', 'Audit Request Task'))
              AND OwnerId != NULL
              AND WhatId != NULL
        ];

        // Group tasks by the task owner
        Map<Id, List<Task>> userTaskMap = new Map<Id, List<Task>>();
        for (Task task : openTasks) {
            if (!userTaskMap.containsKey(task.OwnerId)) {
                userTaskMap.put(task.OwnerId, new List<Task>());
            }
            userTaskMap.get(task.OwnerId).add(task);
        }

        // Send Notifications
        sendTaskNotifications(userTaskMap);
    }

    // Method to send email notifications
    private static void sendTaskNotifications(Map<Id, List<Task>> userTaskMap) {
        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();

        // Generate the base URL using System.URL.getOrgDomainUrl()
        String baseUrl = System.URL.getOrgDomainUrl().toExternalForm();

        // Fetch the email template using its unique name
        EmailTemplate emailTemplate = [
            SELECT Id, Subject, HtmlValue 
            FROM EmailTemplate 
            WHERE DeveloperName = 'Open_Audit_Task' 
            LIMIT 1
        ];

        if (emailTemplate == null) {
            System.debug('Error: Email Template not found.');
            return;
        }

        // Retrieve the Org-Wide Email Address to use for the sender
        OrgWideEmailAddress sender = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address = 'audits@renegadeinsurance.com'
            AND IsVerified = true
            LIMIT 1
        ];

        // Loop through the userTaskMap to prepare emails for each user
        for (Id userId : userTaskMap.keySet()) {
            List<Task> userTasks = userTaskMap.get(userId);

            // Generate Task Links and Prepare Email Content
            String taskDetails = '';  // Variable to accumulate task details
            Integer taskCount = userTasks.size(); // Count total tasks

            // Loop through all the tasks for the user
            for (Task task : userTasks) {
                String taskLink = baseUrl + '/lightning/r/Task/' + task.Id + '/view'; // Task Link
                String taskOwnerName = task.Owner != null ? task.Owner.Name : 'N/A'; // Ensure task Owner exists
                
                // Create a row in the table for the task, including a clickable "View" link
                taskDetails += '<tr>'
                    + '<td><a href="' + taskLink + '" target="_blank">View</a></td>'  // Action link
                    + '<td>' + task.Subject + '</td>' // Subject
                    + '<td>' + (task.ActivityDate != null ? task.ActivityDate.format() : 'N/A') + '</td>'  // Due Date (Activity Date)
                    + '<td>' + (task.CreatedDate != null ? task.CreatedDate.format() : 'N/A') + '</td>'  // Created Date
                    + '</tr>';
            }

            // Prepare Email
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setTargetObjectId(userId); // Ensure this is a valid userId (check if the user exists)
            email.setSubject(emailTemplate.Subject);

            // Replace placeholders in the email template
            String emailBody = emailTemplate.HtmlValue;
            emailBody = emailBody.replace('{!taskEmailContents}', taskDetails); // Insert task details
            emailBody = emailBody.replace('{!ownerName}', userTasks[0].Owner.Name); // Insert Owner Name
            emailBody = emailBody.replace('{!totalTasks}', '<strong>' + String.valueOf(taskCount) + '</strong>'); // Insert Total Task Count in bold

            // Adding CC
            List<String> ccAddresses = new List<String>{'audits@renegadeinsurance.com'}; // Add the CC addresses here
            email.setCcAddresses(ccAddresses);

            // Set the Org-Wide Email Address as the sender
            email.setOrgWideEmailAddressId(sender.Id);

            // Set the email body
            email.setHtmlBody(emailBody);
            email.setSaveAsActivity(false);  // Disable logging email activity
            
            emailList.add(email);
        }

        // Send Emails in Batch
        if (!emailList.isEmpty()) {
            try {
                Messaging.sendEmail(emailList);
            } catch (Exception e) {
                System.debug('Error sending emails: ' + e.getMessage());
            }
        }
    }

    // Implement the execute method required for schedulable classes
    public void execute(SchedulableContext context) {
        sendWeeklyReminder();  // Call the main method that processes and sends the emails
    }
}
