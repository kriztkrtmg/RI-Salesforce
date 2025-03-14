@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_ProductOffering_TaskHandler {
    
    public static final Id CROSS_SELL_RT_ID = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('Cross_Sell_Task')
        .getRecordTypeId(); 
    
    public static void createTasksForProductOfferings(List<Product_Offering__c> productOfferings) {
        List<Task> tasksToInsert = new List<Task>();
        
        // Query the necessary fields from Product Offering and related Policy
        List<Product_Offering__c> offerings = [
            SELECT Id, 
            Is_it_currently_Insured__c,
            Info_unavailable_needs_instant_quote__c,
            Policy_Type__c, 
            Current_Carrier__r.Name, 
            Current_Premium__c, 
            Current_Expiration__c, 
            Remarks__c,
            Interested__c,
            Follow_Up_Date__c, 
            CreatedBy.Name,
            CreatedDate,
            Cross_Sell_Policy__c,
            Master_Policy__r.VRNA__House__c,
            Master_Policy__r.VRNA__Account_Manager__c,
            Cross_Sell_Policy__r.VRNA__House__c,
            Cross_Sell_Policy__r.VRNA__Account_Manager__c,
            Cross_Sell_Policy__r.CreatedDate, 
            Cross_Sell_Policy__r.VRNA__Primary_Producer__c, 
            Cross_Sell_Policy__r.VRNA__Account__r.Name,
            Cross_Sell_Policy__r.VRNA__Account__r.Phone,
            Cross_Sell_Policy__r.VRNA__Account__r.VRNA__Email__c
            FROM Product_Offering__c  
            WHERE Id IN :productOfferings 
            AND Cross_Sell_Policy__c != NULL  
            AND Cross_Sell_Policy__r.Cross_Sell__c = TRUE  
            AND Cross_Sell_Policy__r.Cross_Sell_Source__c = 'Identified Offering'
        ];

        if (offerings.isEmpty()) {
            return;
        }
        
        Set<Id> ownerIds = new Set<Id>();
        for (Product_Offering__c offering : offerings) {
            String ownerId = offering.Master_Policy__r.VRNA__House__c ? offering.Master_Policy__r.VRNA__Account_Manager__c : offering.Cross_Sell_Policy__r.VRNA__Primary_Producer__c;
            if (ownerId != null) {
                ownerIds.add(ownerId);
            }
        }
        
        Map<Id, User> userMap = getUserMap(ownerIds);
        if (userMap.isEmpty()) {
            return;
        }
        
        // Loop through the product offerings and create tasks to insert
        for (Product_Offering__c offering : offerings) {
            Task newTask = createTask(offering,userMap);
            if (newTask != null) {
                tasksToInsert.add(newTask);
            }
        }  
        
        if (!tasksToInsert.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(tasksToInsert, false);
            logSaveResults(results);

            // Send emails after tasks are inserted
            List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
            for (Integer i = 0; i < tasksToInsert.size(); i++) {
                if (results[i].isSuccess()) {
                    Messaging.SingleEmailMessage email = sendEmailToOwner(tasksToInsert[i], offerings[i], userMap);
                    if (email != null) {
                        emails.add(email);
                    }
                }
            }
            
            // Send emails only if there are valid messages to send
            if (!emails.isEmpty()) {
                sendEmails(emails);
            }

        }
    }

    private static Map<Id, User> getUserMap(Set<Id> ownerIds) {
        return new Map<Id, User>([
            SELECT Id, Email, Name FROM User WHERE Id IN :ownerIds and IsActive = true
        ]);
    }
    
    // Log save results, handling errors in bulk
    private static void logSaveResults(List<Database.SaveResult> results) {
        List<String> errorMessages = new List<String>();
        
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                errorMessages.add('Failed to save record. Errors: ' + result.getErrors());
            }
        }
        
        if (!errorMessages.isEmpty()) {
            Logger.error(String.join(errorMessages, '\n'));
            Logger.saveLog();
        }
    }
    
    // Create a task based on the product offering's details
    public static Task createTask(Product_Offering__c offering,Map<Id, User> userMap ) {
        Task newTask = new Task();
        String ownerId = offering.Master_Policy__r.VRNA__House__c ? offering.Master_Policy__r.VRNA__Account_Manager__c : offering.Cross_Sell_Policy__r.VRNA__Primary_Producer__c;
        if (!userMap.containsKey(ownerId)) {
            return null; // Skip if owner is not found
        }

        newTask.OwnerId = ownerId;
        newTask.WhatId = offering.Cross_Sell_Policy__c;
        newTask.RecordTypeId = CROSS_SELL_RT_ID;
        newTask.Status = 'Not Started';

        
        // Determine task type and priority based on conditions

         if ((offering.Is_it_currently_Insured__c == 'Yes' || offering.Is_it_currently_Insured__c == 'Maybe') && offering.Info_unavailable_needs_instant_quote__c == TRUE) {
            newTask.Subject = 'Cross-Sell ' + offering.Policy_Type__c + ' - ' + offering.Cross_Sell_Policy__r.VRNA__Account__r.Name +' - Lead by ' + offering.CreatedBy.Name;
            newTask.Priority = 'High';
            newTask.Type = 'Instant Cross-sell Quote';
            newTask.ActivityDate = System.today();
            newTask.Description = buildTaskDescription(offering, 'Needs Instant Quote');
        }
        else if (offering.Is_it_currently_Insured__c == 'No' && offering.Info_unavailable_needs_instant_quote__c == TRUE) {
            newTask.Subject = 'Cross-Sell ' + offering.Policy_Type__c + ' - ' + offering.Cross_Sell_Policy__r.VRNA__Account__r.Name + ' is uninsured - Lead by ' + offering.CreatedBy.Name;
            newTask.Priority = 'Normal';
            newTask.Type = 'Instant Cross-sell Quote';
            newTask.ActivityDate = System.today();
            newTask.Description = buildTaskDescription(offering, 'Not Insured Needs Instant Quote');
        } 
        else if (offering.Is_it_currently_Insured__c == 'Yes' && offering.Current_Expiration__c != null) {
            newTask.Subject = 'Cross-Sell ' + offering.Policy_Type__c + ' - ' + offering.Cross_Sell_Policy__r.VRNA__Account__r.Name + ' - Lead by ' + offering.CreatedBy.Name;
            newTask.Priority = 'High';
            newTask.Type = 'Instant Cross-sell Quote';
            newTask.ActivityDate = System.today();
            newTask.Description = buildTaskDescription(offering, 'Currently Insured with Expiration');
        } 
        else if (offering.Is_it_currently_Insured__c == 'No' && offering.Follow_Up_Date__c != NULL) {
            newTask.Subject = 'Cross-Sell ' + offering.Policy_Type__c + ' - ' + offering.Cross_Sell_Policy__r.VRNA__Account__r.Name + ' - Lead by ' + offering.CreatedBy.Name + ' Follow-up on ' +
                DateTime.newInstance(offering.Follow_Up_Date__c.dateGmt(), Time.newInstance(0, 0, 0, 0)).format('MM/dd/yyyy'); 
            newTask.Priority = 'Normal';
            newTask.Type = 'Cross-sell Quote';
            newTask.ActivityDate = offering.Follow_Up_Date__c.dateGmt();
            newTask.Description = buildTaskDescription(offering, 'Not Insured with Follow-up Date');
        } 

        else if (offering.Is_it_currently_Insured__c == 'Maybe' && offering.Follow_Up_Date__c != NULL) {
            newTask.Subject = 'Cross-Sell ' + offering.Policy_Type__c + ' - ' + offering.Cross_Sell_Policy__r.VRNA__Account__r.Name + ' Lead by ' + offering.CreatedBy.Name + ' Follow-up on ' +
                DateTime.newInstance(offering.Follow_Up_Date__c.dateGmt(), Time.newInstance(0, 0, 0, 0)).format('MM/dd/yyyy');
            newTask.Priority = 'Normal';
            newTask.Type = 'Cross-sell Quote';
            newTask.ActivityDate = offering.Follow_Up_Date__c.dateGmt();
            newTask.Description = buildTaskDescription(offering, 'Maybe Insured with Follow-up Date');
        } else {
            return null; // Skip if no conditions are met
        }
        
        return newTask;
    }
    
    // Method to build the task description dynamically
    public static String buildTaskDescription(Product_Offering__c offering, String scenario) {
        String description = buildCommonDescription(offering);
        
        // Scenario-specific fields
        switch on scenario {
            when 'Currently Insured with Expiration' {
                description += buildCurrentlyInsuredDescription(offering);
            }
            when 'Needs Instant Quote' {
                description = 'This client needs ' + offering.Policy_Type__c + ' quote instantly!.\n' + description;
            }
            when 'Not Insured with Follow-up Date' {
                description = buildNotInsuredFollowUpDescription(offering) + description;
            }
            when 'Not Insured Needs Instant Quote' {
                description = buildNotInsuredInstantQuoteDescription(offering) + description;
            }
            when 'Maybe Insured with Follow-up Date' {
                description = buildMaybeInsuredFollowUpDescription(offering) + description ;
            }
        }
        
        description += 'Remarks: ' + sanitizeRemarks(offering.Remarks__c) + '\n';
        
        return description;
    }
    
    // Method to build common fields
    private static String buildCommonDescription(Product_Offering__c offering) {
        return 'Client Name: ' + (offering.Cross_Sell_Policy__r.VRNA__Account__r.Name != null ? offering.Cross_Sell_Policy__r.VRNA__Account__r.Name : '') + '\n' +
            'Phone: ' + (offering.Cross_Sell_Policy__r.VRNA__Account__r.Phone != null ? offering.Cross_Sell_Policy__r.VRNA__Account__r.Phone : '') + '\n' +
            'Email: ' + (offering.Cross_Sell_Policy__r.VRNA__Account__r.VRNA__Email__c != null ? offering.Cross_Sell_Policy__r.VRNA__Account__r.VRNA__Email__c : '') + '\n';
    }
    
    // Method for "Currently Insured with Expiration" scenario
    private static String buildCurrentlyInsuredDescription(Product_Offering__c offering) {
        return 'Current Carrier: ' + (offering.Current_Carrier__r != null && offering.Current_Carrier__r.Name != null ? offering.Current_Carrier__r.Name : '') + '\n' +
            'Current Premium: ' + (offering.Current_Premium__c != null ? String.valueOf(offering.Current_Premium__c) : '') + '\n' +
            'Current Expiration: ' + (offering.Current_Expiration__c != null ? offering.Current_Expiration__c.format() : '') + '\n';
    }
    
    // Method for "Not Insured with Follow-up Date" scenario
    private static String buildNotInsuredFollowUpDescription(Product_Offering__c offering) {
        return 'Client is not insured! - Please follow-up with a ' + offering.Policy_Type__c + ' quote on ' +
            DateTime.newInstance(offering.Follow_Up_Date__c.dateGmt(), Time.newInstance(0, 0, 0, 0)).format('MM/dd/yyyy') + '\n';
    }
    
    // Method for "Not Insured Needs Instant Quote" scenario
    private static String buildNotInsuredInstantQuoteDescription(Product_Offering__c offering) {
        return 'Client is not insured! - Instantly Follow Today ' + System.today().format() + '\n' +
            'Interest Level: ' + offering.Interested__c + '\n';
    }
    
    // Method for "Maybe Insured with Follow-up Date" scenario
    private static String buildMaybeInsuredFollowUpDescription(Product_Offering__c offering) {
        return 'Please follow-up with a ' + offering.Policy_Type__c + ' quote on ' +
            DateTime.newInstance(offering.Follow_Up_Date__c.dateGmt(), Time.newInstance(0, 0, 0, 0)).format('MM/dd/yyyy') + '\n';
    }
    
    // Method to sanitize remarks
    private static String sanitizeRemarks(String remarks) {
        if (remarks == null){ return '';}
        return remarks.contains('<') ? remarks.replaceAll('<[^>]+>', '') : remarks;
    }
    
    // Method to send email to the task owner (Account Manager or Primary Producer)
    public static Messaging.SingleEmailMessage sendEmailToOwner(Task task, Product_Offering__c offering, Map<Id, User> userMap) {
        try {
            User owner = userMap.get(task.OwnerId);
            
            if (owner != null && owner.Email != null) {
                // Create the email message
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                
                // Set recipients
                email.setToAddresses(new String[]{owner.Email});
                
                // Set sender display name to customize "from" field
                email.setSenderDisplayName('Cross-Sell Notification');
                
                // Set reply-to as current user
                String currentUserEmail = UserInfo.getUserEmail();
                email.setReplyTo(currentUserEmail);
                
                // Set subject - exactly as specified
                email.setSubject('New Cross-sell Opportunity!');
                
                // Generate Task URL
                String taskUrl = System.Url.getOrgDomainUrl().toExternalForm() + '/' + task.Id;
                // Determine Due Date based on task priority
                String dueDate = (task.Priority == 'High') 
                    ? System.today().format() 
                    : DateTime.newInstance(task.ActivityDate, Time.newInstance(0, 0, 0, 0)).format('MM/dd/yyyy');
                
                // Build email body dynamically based on the task description
                String emailBody = 
                    'Activity Type: ' + task.Type + '\n' +
                    '\n' + 
                    'Title: ' + task.Subject + '\n' + 
                    'Related to: ' + offering.Cross_Sell_Policy__r.VRNA__Account__r.Name + ' - ' + offering.Policy_Type__c + '\n' +
                    '\n' + 
                    'Task Link: ' + taskUrl + '\n' +
                    'Assigned to: ' + owner.Name + '\n' +
                    'Due Date: ' + dueDate + '\n' + 
                    'Priority: ' + task.Priority + '\n' +
                    '\n' + 
                    task.Description + '\n' +
                    '\n' +
                    'Best Regards' +
                    '\n' +
                    'Renegade Insurance';
                
                email.setPlainTextBody(emailBody);
                String htmlBody = emailBody.replace('\n', '<br/>');
                email.setHtmlBody('<div style="font-family: Arial, sans-serif; line-height: 1.60;">' + htmlBody + '</div>');
                email.setSaveAsActivity(false);
                
                return email; // Return the email object instead of sending it directly
            }
        } catch (Exception e) {
            System.debug('Error sending email: ' + e.getMessage());   
        }
        return null; // Return null if no email is created
    }
    private static void sendEmails(List<Messaging.SingleEmailMessage> emails) {
        List<Messaging.SendEmailResult> emailResults = Messaging.sendEmail(emails);
        for (Messaging.SendEmailResult result : emailResults) {
            if (result.isSuccess()) {
                continue;
            }
            Logger.error('Failed to send email notification: ' + result.getErrors()[0].getMessage());
            Logger.saveLog();
        }
    }
}