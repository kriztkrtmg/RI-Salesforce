/**
 * @description       : Controller to support the email Broadcast Utility
 * @author            : Arijeet
 * @last modified on  : 03-22-2025
**/
public without sharing class RI_EmailBroadcastController {
    
    private static final String EMAIL_FOLDER_NAME = 'Salesforce Automation Templates';
    private static final String ORG_WIDE_EMAIL = 'donotreply@renegadeinsurance.com';
    
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getEmailTemplates() {
        List<Map<String, String>> templates = new List<Map<String, String>>();
        
        for (EmailTemplate template : [
            SELECT Id, Name, Description, Subject, Folder.Name
            FROM EmailTemplate
            WHERE IsActive = true
            AND Folder.Name = :EMAIL_FOLDER_NAME
            ORDER BY Subject ASC
        ]) {
            templates.add(new Map<String, String>{
                'Id' => template.Id,
                'Name' => template.Name,
                'Description' => template.Description,
                'Subject' => template.Subject,
                'FolderName' => template.Folder.Name
            });
        }
        
        return templates;
    }

    @AuraEnabled
    public static Map<String, Object> previewRecipients(Map<String, Object> filterParams, Integer pageNumber, Integer pageSize) {
        try {
            String baseQuery = buildQuery(filterParams, false);
            
            // Add pagination
            Integer offset = (pageNumber - 1) * pageSize;
            String query = baseQuery + ' LIMIT :pageSize OFFSET :offset';
            
            // Execute the query
            List<Account> accounts = Database.query(query);
            
            // Get total count
            String countQuery = 'SELECT COUNT() ' + baseQuery.substring(baseQuery.indexOf('FROM'));
            Integer totalCount = Database.countQuery(countQuery);
            
            // Return result
            return new Map<String, Object>{
                'records' => accounts,
                'totalCount' => totalCount
            };
        } catch (Exception e) {
            throw new AuraHandledException('Error previewing recipients: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static Integer sendEmailBroadcast(
        Map<String, Object> filterParams, 
        String emailTemplateId, 
        Integer batchSize) 
    {
        try {
            // Validate input
            if (String.isBlank(emailTemplateId)) {
                throw new AuraHandledException('Email template ID is required');
            }
            
            // Get template and validate
            EmailTemplate template;
            try {
                template = [SELECT Id FROM EmailTemplate WHERE Id = :emailTemplateId LIMIT 1];
            } catch (Exception e) {
                throw new AuraHandledException('Email template not found');
            }
            
            // Get recipients
            String query = buildQuery(filterParams, true);
            List<Account> accounts = Database.query(query);
            
            if (accounts.isEmpty()) {
                return 0;
            }
            
            // Send emails in batch
            return sendEmails(accounts, template.Id, batchSize);
        } catch (Exception e) {
            throw new AuraHandledException('Error sending email broadcast: ' + e.getMessage());
        }
    }
    
    private static String buildQuery(Map<String, Object> filterParams, Boolean forSending) 
    {
        // Start building query
        String baseQuery = 'SELECT Id, Name, VRNA__Email__c, Branch__c ' +
                           'FROM Account ' +
                           'WHERE Id IN ( ' +
                           '    SELECT VRNA__Account__c ' +
                           '    FROM VRNA__Policy__c ' +
                           '    WHERE ';
        
        // Build policy filter conditions
        List<String> policyConditions = buildPolicyConditions(filterParams);
        baseQuery += String.join(policyConditions, ' AND ') + ')';
        
        // Add account filters
        List<String> accountConditions = buildAccountConditions(filterParams);
        
        // Combine account conditions
        if (!accountConditions.isEmpty()) {
            baseQuery += ' AND ' + String.join(accountConditions, ' AND ');
        }
        
        return baseQuery;
    }
    
    private static List<String> buildPolicyConditions(Map<String, Object> filterParams) {
        List<String> policyConditions = new List<String>();
        
        // Date filters with appropriate defaults
        String effectiveDateFrom = filterParams.get('effectiveDateFrom') != null 
            ? formatDate(filterParams.get('effectiveDateFrom'))
            : 'TODAY';
        policyConditions.add('VRNA__Effective_Date__c <= ' + effectiveDateFrom);
        
        if (filterParams.get('effectiveDateTo') != null) {
            policyConditions.add('VRNA__Effective_Date__c <= ' + formatDate(filterParams.get('effectiveDateTo')));
        }
        
        String expirationDateFrom = filterParams.get('expirationDateFrom') != null 
            ? formatDate(filterParams.get('expirationDateFrom'))
            : 'TODAY';
        policyConditions.add('VRNA__Expiration_Date__c >= ' + expirationDateFrom);
        
        if (filterParams.get('expirationDateTo') != null) {
            policyConditions.add('VRNA__Expiration_Date__c <= ' + formatDate(filterParams.get('expirationDateTo')));
        }
        
        // Add other filters
        addInClauseFilter(policyConditions, filterParams, 'policyStatus', 'VRNA__Status__c');
        
        // CCV Policy filter
        if (filterParams.get('ccvPolicy') != null) {
            policyConditions.add('CCV_Policy__c = ' + filterParams.get('ccvPolicy'));
        }
        
        return policyConditions;
    }
    
    private static List<String> buildAccountConditions(Map<String, Object> filterParams) {
        List<String> accountConditions = new List<String>();
        
        // Always filter for accounts with email
        accountConditions.add('VRNA__Email__c != null');
        accountConditions.add('VRNA__Email__c != \'\'');
        
        // Add filters for record types and branches
        addInClauseFilter(accountConditions, filterParams, 'recordType', 'recordTypeId');
        addInClauseFilter(accountConditions, filterParams, 'branch', 'Branch__c');
        
        // Automated Communication filter
        if (filterParams.get('automatedCommunication') != null) {
            accountConditions.add('Automated_Insured_Communication__c = ' + filterParams.get('automatedCommunication'));
        }
        
        return accountConditions;
    }
    
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void addInClauseFilter(List<String> conditions, Map<String, Object> params, 
                                         String paramKey, String fieldName) {
        if (params.get(paramKey) == null) {return;}
        
        List<Object> values = (List<Object>)params.get(paramKey);
        if (values != null && !values.isEmpty()) {
            List<String> escapedValues = new List<String>();
            for (Object value : values) {
                escapedValues.add('\'' + String.escapeSingleQuotes(String.valueOf(value)) + '\'');
            }
            conditions.add(fieldName + ' IN (' + String.join(escapedValues, ',') + ')');
        }
    }
    
    private static String formatDate(Object dateObj) {
        if (dateObj == null) {return null;}
        
        String dateStr = String.valueOf(dateObj);
        // If it's already in YYYY-MM-DD format, use it directly without quotes
        if (dateStr.length() == 10 && dateStr.countMatches('-') == 2) {
            return dateStr;
        }
        
        try {
            // Simple date conversion using Date.valueOf()
            return String.valueOf(Date.valueOf(dateStr));
        } catch (Exception e) {
            // Fallback to a safe default like today
            return 'TODAY';
        }
    }
    
    private static Integer sendEmails(List<Account> accounts, Id templateId, Integer batchSize) {
        // Set up email lists
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        Integer sentCount = 0;
    
        // Get org-wide email address
        OrgWideEmailAddress sender = getOrgWideEmailAddress();
        if (sender == null) {return 0;}
        
        // Query all related Contacts in one query
        Map<Id, Contact> accountToContactMap = getPrimaryContactsByAccount(accounts);
        
        // Process in batches to avoid limits
        for (Account acc : accounts) {            
            if (accountToContactMap.containsKey(acc.Id)) {
                Contact receiver = accountToContactMap.get(acc.Id);
                emails.add(createEmail(receiver.Id, acc.Id, templateId, sender));
                
                // Process in batches
                if (emails.size() == batchSize) {
                    sentCount += sendEmailBatch(emails);
                    emails.clear();
                }
            }
        }
        
        // Send any remaining emails
        if (!emails.isEmpty()) {
            sentCount += sendEmailBatch(emails);
        }
        
        return sentCount;
    }
    
    private static OrgWideEmailAddress getOrgWideEmailAddress() {
        try {
            return [SELECT Id, Address 
                    FROM OrgWideEmailAddress 
                    WHERE Address = :ORG_WIDE_EMAIL 
                    AND IsVerified = true 
                    LIMIT 1];
        } catch (Exception e) {
            System.debug('Error finding org-wide email address: ' + e.getMessage());
            return null;
        }
    }
    
    private static Map<Id, Contact> getPrimaryContactsByAccount(List<Account> accounts) {
        Set<Id> accountIds = new Set<Id>();
        for(Account acc : accounts) {
            accountIds.add(acc.Id);
        }
        
        Map<Id, Contact> accountToContactMap = new Map<Id, Contact>();
        for(Contact c : [SELECT Id, Email, AccountId 
                        FROM Contact 
                        WHERE AccountId IN :accountIds 
                        AND Email != null
                        ORDER BY CreatedDate ASC]) {
            // Use the first (primary or oldest) contact per account
            if(!accountToContactMap.containsKey(c.AccountId)) {
                accountToContactMap.put(c.AccountId, c);
            }
        }
        return accountToContactMap;
    }
    
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static Messaging.SingleEmailMessage createEmail(Id contactId, Id accountId, Id templateId, OrgWideEmailAddress sender) {
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setTargetObjectId(contactId);
        email.setTemplateId(templateId);
        email.setSaveAsActivity(true);
        email.setReplyTo(sender.Address);
        email.setWhatId(accountId); // Related to account
        email.setOrgWideEmailAddressId(sender.Id);
        return email;
    }
    
    private static Integer sendEmailBatch(List<Messaging.SingleEmailMessage> emails) {
        try {
            Messaging.sendEmail(emails);
            return emails.size();
        } catch (Exception e) {
            System.debug('Error sending emails: ' + e.getMessage());
            return 0;
        }
    }
}