/**
 * @description Service class for sending task notification emails for opened task summary report class ( RI_OpenedTaskSummaryReport.cls )
 * @author Sumee
 * @date 2025-12-10
 */
public without sharing class RI_TaskNotificationService {
    /**
     * @description Sends email notifications to task owners with their incomplete audit tasks
     * @param dto DTO containing all required data for sending notifications
     */
    public static void sendTaskNotifications(RI_OpenedTaskSummaryReportDto dto) {
        List<Messaging.SingleEmailMessage> emailList = buildEmailList(dto);
        sendEmails(emailList);
    }

    /**
     * @description Builds list of email messages from DTO
     * @param dto DTO containing all required data
     * @return List of email messages
     */
    private static List<Messaging.SingleEmailMessage> buildEmailList(RI_OpenedTaskSummaryReportDto dto) {
        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();

        EmailTemplate emailTemplate = getEmailTemplate();
        if (emailTemplate == null) {
            return emailList;
        }

        OrgWideEmailAddress sender = getOrgWideEmailAddress();
        if (sender == null) {
            return emailList;
        }

        String baseUrl = System.URL.getOrgDomainUrl().toExternalForm();

        // Create email context
        EmailContext emailContext = new EmailContext();
        emailContext.accountMap = dto.accountMap;
        emailContext.policyMap = dto.policyMap;
        emailContext.policyBranchManagerEmailMap = dto.policyBranchManagerEmailMap;
        emailContext.emailTemplate = emailTemplate;
        emailContext.sender = sender;
        emailContext.baseUrl = baseUrl;

        // Iterate over the tasks grouped by user to prepare emails
        for (Id userId : dto.userTaskMap.keySet()) {
            Messaging.SingleEmailMessage email = buildEmailForUser(userId, dto.userTaskMap.get(userId), emailContext);
            if (email != null) {
                emailList.add(email);
            }
        }

        return emailList;
    }

    /**
     * @description Gets email template for audit tasks
     * @return EmailTemplate or null if not found
     */
    private static EmailTemplate getEmailTemplate() {
        // Validate CRUD permissions before querying EmailTemplate
        if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            Logger.error('Insufficient permissions to access EmailTemplate records');
            Logger.saveLog();
            return null;
        }

        List<EmailTemplate> emailTemplates = [
            SELECT Id, Subject, HtmlValue
            FROM EmailTemplate
            WHERE DeveloperName = 'Open_Audit_Task'
            LIMIT 1
        ];

        if (emailTemplates.isEmpty()) {
            return null;
        }

        return emailTemplates[0];
    }

    /**
     * @description Gets org-wide email address
     * @return OrgWideEmailAddress or null if not found
     */
    private static OrgWideEmailAddress getOrgWideEmailAddress() {
        // Validate CRUD permissions before querying OrgWideEmailAddress
        if (!Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
            Logger.error('Insufficient permissions to access OrgWideEmailAddress records');
            Logger.saveLog();
            return null;
        }

        List<OrgWideEmailAddress> senders = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address = 'audits@renegadeinsurance.com' AND IsVerified = TRUE
            LIMIT 1
        ];

        if (senders.isEmpty()) {
            Logger.error('Error: Org-Wide Email Address not found.');
            Logger.saveLog();
            return null;
        }

        return senders[0];
    }

    /**
     * @description Builds email message for a specific user
     * @param userId User ID
     * @param userTasks List of tasks for the user
     * @param emailContext Email context containing all required data
     * @return SingleEmailMessage or null if error
     */
    private static Messaging.SingleEmailMessage buildEmailForUser(
        Id userId,
        List<Task> userTasks,
        EmailContext emailContext
    ) {
        String taskDetails = buildTaskDetails(userTasks, emailContext);
        String emailBody = buildEmailBody(emailContext.emailTemplate, taskDetails, userTasks);
        List<String> ccAddresses = buildCcAddresses(
            emailContext.policyBranchManagerEmailMap,
            userTasks,
            emailContext.policyMap
        );

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setTargetObjectId(userId);
        email.setSubject(emailContext.emailTemplate.Subject);
        email.setCcAddresses(ccAddresses);
        email.setOrgWideEmailAddressId(emailContext.sender.Id);
        email.setHtmlBody(emailBody);
        email.setSaveAsActivity(false);

        return email;
    }

    /**
     * @description Inner class to hold email context data
     */
    private class EmailContext {
        public Map<Id, Account> accountMap;
        public Map<Id, VRNA__Policy__c> policyMap;
        public Map<Id, String> policyBranchManagerEmailMap;
        public EmailTemplate emailTemplate;
        public OrgWideEmailAddress sender;
        public String baseUrl;
    }

    /**
     * @description Builds HTML task details string
     * @param userTasks List of tasks
     * @param emailContext Email context containing all required data
     * @return HTML string with task details
     */
    private static String buildTaskDetails(List<Task> userTasks, EmailContext emailContext) {
        String taskDetails = '';

        for (Task task : userTasks) {
            TaskRowData rowData = extractTaskRowData(task, emailContext);
            taskDetails += buildTaskRow(rowData, emailContext.baseUrl);
        }

        return taskDetails;
    }

    /**
     * @description Extracts data for a task row
     * @param task Task record
     * @param emailContext Email context
     * @return TaskRowData with extracted information
     */
    private static TaskRowData extractTaskRowData(Task task, EmailContext emailContext) {
        TaskRowData rowData = new TaskRowData();
        rowData.taskId = task.Id;
        rowData.subject = task.Subject;
        rowData.activityDate = task.ActivityDate;

        VRNA__Policy__c policy = emailContext.policyMap.get(task.WhatId);
        if (policy != null) {
            rowData.policyNumber = policy.VRNA__Policy_Number__c;
            rowData.branch = String.isNotBlank(policy.VRNA__Branch__c) ? policy.VRNA__Branch__c : '';
            Account account = emailContext.accountMap.get(policy.VRNA__Account__c);
            rowData.insuredName = account != null ? account.Name : 'Null';
        }

        return rowData;
    }

    /**
     * @description Builds HTML row for a task
     * @param rowData Task row data
     * @param baseUrl Base URL for Salesforce org
     * @return HTML row string
     */
    private static String buildTaskRow(TaskRowData rowData, String baseUrl) {
        String taskLink = baseUrl + '/lightning/r/Task/' + rowData.taskId + '/view';
        String activityDateStr = rowData.activityDate != null ? rowData.activityDate.format() : '';

        return '<tr>' +
            '<td>' +
            rowData.insuredName +
            '</td>' +
            '<td>' +
            rowData.policyNumber +
            '</td>' +
            '<td>' +
            rowData.branch +
            '</td>' +
            '<td>' +
            rowData.subject +
            '</td>' +
            '<td>' +
            activityDateStr +
            '</td>' +
            '<td><a href="' +
            taskLink +
            '" target="_blank">View</a></td>' +
            '</tr>';
    }

    /**
     * @description Inner class to hold task row data
     */
    private class TaskRowData {
        public Id taskId;
        public String insuredName = '';
        public String policyNumber = '';
        public String branch = '';
        public String subject = '';
        public Date activityDate;
    }

    /**
     * @description Collects branch manager emails for user's tasks
     * @param userTasks List of tasks
     * @param policyMap Map of Policy records
     * @param policyBranchManagerEmailMap Map of Policy Id to Branch Manager Email
     * @return Set of branch manager email addresses
     */
    private static Set<String> collectBranchManagerEmails(
        List<Task> userTasks,
        Map<Id, VRNA__Policy__c> policyMap,
        Map<Id, String> policyBranchManagerEmailMap
    ) {
        Set<String> branchManagerEmails = new Set<String>();

        for (Task task : userTasks) {
            String branchManagerEmail = getBranchManagerEmailForTask(task, policyMap, policyBranchManagerEmailMap);
            if (String.isNotBlank(branchManagerEmail)) {
                branchManagerEmails.add(branchManagerEmail);
            }
        }

        return branchManagerEmails;
    }

    /**
     * @description Gets branch manager email for a specific task
     * @param task Task record
     * @param policyMap Map of Policy records
     * @param policyBranchManagerEmailMap Map of Policy Id to Branch Manager Email
     * @return Branch manager email or empty string
     */
    private static String getBranchManagerEmailForTask(
        Task task,
        Map<Id, VRNA__Policy__c> policyMap,
        Map<Id, String> policyBranchManagerEmailMap
    ) {
        VRNA__Policy__c policy = policyMap.get(task.WhatId);
        if (policy == null) {
            return '';
        }
        return policyBranchManagerEmailMap.get(policy.Id);
    }

    /**
     * @description Builds email body with replaced placeholders
     * @param emailTemplate Email template
     * @param taskDetails HTML task details
     * @param userTasks List of user tasks
     * @return Email body string
     */
    private static String buildEmailBody(EmailTemplate emailTemplate, String taskDetails, List<Task> userTasks) {
        String emailBody = emailTemplate.HtmlValue;
        emailBody = emailBody.replace('{!taskEmailContents}', taskDetails);
        emailBody = emailBody.replace('{!ownerName}', userTasks[0].Owner.Name);
        emailBody = emailBody.replace('{!totalTasks}', '<strong>' + String.valueOf(userTasks.size()) + '</strong>');
        return emailBody;
    }

    /**
     * @description Builds CC addresses list
     * @param policyBranchManagerEmailMap Map of Policy Id to Branch Manager Email
     * @param userTasks List of user tasks
     * @param policyMap Map of Policy records
     * @return List of CC email addresses
     */
    private static List<String> buildCcAddresses(
        Map<Id, String> policyBranchManagerEmailMap,
        List<Task> userTasks,
        Map<Id, VRNA__Policy__c> policyMap
    ) {
        List<String> ccAddresses = new List<String>{ 'audits@renegadeinsurance.com' };
        Set<String> branchManagerEmails = collectBranchManagerEmails(userTasks, policyMap, policyBranchManagerEmailMap);
        if (!branchManagerEmails.isEmpty()) {
            ccAddresses.addAll(new List<String>(branchManagerEmails));
        }
        return ccAddresses;
    }

    /**
     * @description Sends email messages
     * @param emailList List of email messages to send
     */
    private static void sendEmails(List<Messaging.SingleEmailMessage> emailList) {
        if (!emailList.isEmpty()) {
            try {
                Messaging.sendEmail(emailList, false);
            } catch (Exception e) {
                Logger.error('Error sending emails: ' + e.getMessage(), e);
                Logger.saveLog();
            }
        }
    }
}
