@SuppressWarnings('PMD.CognitiveComplexity')
public without sharing class RI_OpenedTaskSummaryReport implements Schedulable {

    // Core method to send the weekly reminders to the users
    public static void sendWeeklyReminder() {
        // Query for open tasks with specified subjects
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
        Set<Id> policyIds = new Set<Id>();

        // Collect all WhatIds that refer to Policy objects
        for (Task task : openTasks) {
            if (task.WhatId != null) {
                policyIds.add(task.WhatId); // Add the Policy Id to the set
            }
            if (!userTaskMap.containsKey(task.OwnerId)) {
                userTaskMap.put(task.OwnerId, new List<Task>());
            }
            userTaskMap.get(task.OwnerId).add(task);
        }

        // Query for Policy details using the collected Policy Ids
        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>();
        if (!policyIds.isEmpty()) {
            policyMap = new Map<Id, VRNA__Policy__c>([
                SELECT Id, VRNA__Policy_Number__c, VRNA__Account__c 
                FROM VRNA__Policy__c 
                WHERE Id IN :policyIds
            ]);
        }

        // Query for Account details using the AccountIds from Policies
        Set<Id> accountIds = new Set<Id>();
        for (VRNA__Policy__c policy : policyMap.values()) {
            accountIds.add(policy.VRNA__Account__c); // Collect AccountIds from Policy records
        }
        
        Map<Id, Account> accountMap = new Map<Id, Account>();
        if (!accountIds.isEmpty()) {
            accountMap = new Map<Id, Account>([
                SELECT Id, Name 
                FROM Account 
                WHERE Id IN :accountIds
            ]);
        }

        // Send the task notifications to users
        sendTaskNotifications(userTaskMap, accountMap, policyMap);
    }

    // Method to send email notifications to task owners
    private static void sendTaskNotifications(Map<Id, List<Task>> userTaskMap, Map<Id, Account> accountMap, Map<Id, VRNA__Policy__c> policyMap) {
        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();

        // Get the base URL of the Salesforce organization
        String baseUrl = System.URL.getOrgDomainUrl().toExternalForm();

        // Retrieve the email template by its DeveloperName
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

        // Retrieve the verified Org-Wide Email Address
        OrgWideEmailAddress sender = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address = 'audits@renegadeinsurance.com'
            AND IsVerified = true
            LIMIT 1
        ];

        // Iterate over the tasks grouped by user to prepare emails
        for (Id userId : userTaskMap.keySet()) {
            List<Task> userTasks = userTaskMap.get(userId);

            // Initialize task details and count
            String taskDetails = '';  
            Integer taskCount = userTasks.size();

            // Loop through the user's tasks to generate HTML for each task
            for (Task task : userTasks) {
                String taskLink = baseUrl + '/lightning/r/Task/' + task.Id + '/view';  // Generate Task Link
                
                // Fetch Insured Name and Policy Number from the related Policy and Account
                String insuredName = 'Null'; // Updated to 'Null' instead of 'N/A'
                String policyNumber = 'Null'; // Updated to 'Null' instead of 'N/A'

                // Get the Policy record from the policyMap using the WhatId
                VRNA__Policy__c policy = policyMap.get(task.WhatId);
                if (policy != null) {
                    policyNumber = policy.VRNA__Policy_Number__c;  // Extract Policy Number
                    Account account = accountMap.get(policy.VRNA__Account__c);  // Get the related Account
                    insuredName = account != null ? account.Name : 'Null';  // Extract Account Name (Insured Name)
                }
                
                // Generate a row for the task with clickable links and relevant data
                taskDetails += '<tr>'
                    + '<td>' + insuredName + '</td>'  // Insured Name (from Account) or 'Null'
                    + '<td>' + policyNumber + '</td>'  // Policy Number (from Policy) or 'Null'
                    + '<td>' + task.Subject + '</td>' // Task Subject
                    + '<td>' + (task.ActivityDate != null ? task.ActivityDate.format() : '') + '</td>'  // Activity Date or blank if null
                    + '<td><a href="' + taskLink + '" target="_blank">View</a></td>'  // Task Link
                    + '</tr>';
            }

            // Prepare the email for the user
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setTargetObjectId(userId);  // Set the recipient user
            email.setSubject(emailTemplate.Subject);

            // Replace placeholders in the email template with task details
            String emailBody = emailTemplate.HtmlValue;
            emailBody = emailBody.replace('{!taskEmailContents}', taskDetails);  // Insert task details
            emailBody = emailBody.replace('{!ownerName}', userTasks[0].Owner.Name);  // Insert Owner Name
            emailBody = emailBody.replace('{!totalTasks}', '<strong>' + String.valueOf(taskCount) + '</strong>');  // Insert Total Task Count in bold

            // Set up CC recipients
            List<String> ccAddresses = new List<String>{'audits@renegadeinsurance.com'};  // Add CC addresses here
            email.setCcAddresses(ccAddresses);

            // Set the Org-Wide Email Address as the sender
            email.setOrgWideEmailAddressId(sender.Id);

            // Set the email body
            email.setHtmlBody(emailBody);
            email.setSaveAsActivity(false);  // Disable saving the email as activity
            
            emailList.add(email);
        }

        // Send the emails in a batch
        if (!emailList.isEmpty()) {
            try {
                Messaging.sendEmail(emailList, false);
            } catch (Exception e) {
                System.debug('Error sending emails: ' + e.getMessage());
            }
        }
    }

    // Implement the execute method for schedulable classes
    public void execute(SchedulableContext context) {
        sendWeeklyReminder();  // Call the method to process and send emails
    }
}