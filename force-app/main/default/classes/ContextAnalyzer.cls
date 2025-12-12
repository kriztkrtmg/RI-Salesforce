/**
 * @description Analyzes the current Salesforce page context for the chatbot.
 *              Provides methods to detect page types, extract record information,
 *              and generate context-aware suggestions.
 * @author Renegade Insurance
 * @date 2024
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class ContextAnalyzer {
    /**
     * @description Wrapper class for page context information
     */
    public class PageContext {
        @AuraEnabled
        public String pageType { get; set; }
        @AuraEnabled
        public String objectApiName { get; set; }
        @AuraEnabled
        public String recordId { get; set; }
        @AuraEnabled
        public String recordName { get; set; }
        @AuraEnabled
        public String appName { get; set; }
        @AuraEnabled
        public Map<String, Object> recordData { get; set; }
        @AuraEnabled
        public List<String> availableActions { get; set; }
        @AuraEnabled
        public String userContext { get; set; }

        public PageContext() {
            this.recordData = new Map<String, Object>();
            this.availableActions = new List<String>();
        }
    }

    /**
     * @description Analyzes the provided context and enriches it with additional information
     * @param contextJson JSON string containing basic context from LWC
     * @return PageContext with enriched information
     */
    @AuraEnabled(cacheable=true)
    public static PageContext analyzeContext(String contextJson) {
        PageContext context = new PageContext();

        try {
            if (String.isBlank(contextJson)) {
                context.pageType = 'unknown';
                return context;
            }

            Map<String, Object> inputContext = (Map<String, Object>) JSON.deserializeUntyped(contextJson);

            // Extract basic info from input
            context.pageType = getStringValue(inputContext, 'pageType');
            context.objectApiName = getStringValue(inputContext, 'objectApiName');
            context.recordId = getStringValue(inputContext, 'recordId');
            context.appName = getStringValue(inputContext, 'appName');

            // Enrich with record data if we have a record ID
            if (String.isNotBlank(context.recordId) && String.isNotBlank(context.objectApiName)) {
                enrichWithRecordData(context);
            }

            // Add user context
            context.userContext = buildUserContext();

            // Determine available actions
            context.availableActions = getAvailableActions(context);
        } catch (Exception e) {
            Logger.error('ContextAnalyzer.analyzeContext error: ' + e.getMessage());
            context.pageType = 'error';
        }

        return context;
    }

    /**
     * @description Gets record details for context enrichment
     * @param recordId The record ID to look up
     * @param objectApiName The object API name
     * @return Map containing record field values
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getRecordDetails(String recordId, String objectApiName) {
        Map<String, Object> details = new Map<String, Object>();

        try {
            if (String.isBlank(recordId) || String.isBlank(objectApiName)) {
                return details;
            }

            // Get describe info for the object
            Schema.DescribeSObjectResult describeResult = Schema.getGlobalDescribe().get(objectApiName)?.getDescribe();

            if (describeResult == null) {
                return details;
            }

            // Get key fields based on object type
            List<String> fieldsToQuery = getKeyFields(objectApiName);

            // Build dynamic query
            String query =
                'SELECT ' +
                String.join(fieldsToQuery, ', ') +
                ' FROM ' +
                String.escapeSingleQuotes(objectApiName) +
                ' WHERE Id = :recordId LIMIT 1';

            List<SObject> records = Database.query(query);

            if (!records.isEmpty()) {
                SObject record = records[0];
                for (String field : fieldsToQuery) {
                    details.put(field, record.get(field));
                }
            }
        } catch (Exception e) {
            Logger.error('ContextAnalyzer.getRecordDetails error: ' + e.getMessage());
        }

        return details;
    }

    /**
     * @description Gets contextual suggestions based on current page
     * @param pageContext The current page context
     * @return List of suggestion strings
     */
    @AuraEnabled(cacheable=true)
    public static List<String> getContextualSuggestions(String pageContextJson) {
        List<String> suggestions = new List<String>();

        try {
            PageContext context = analyzeContext(pageContextJson);

            if (context.pageType == 'recordPage') {
                suggestions.addAll(getRecordPageSuggestions(context));
            } else if (context.pageType == 'listPage') {
                suggestions.addAll(getListPageSuggestions(context));
            } else if (context.pageType == 'homePage') {
                suggestions.addAll(getHomePageSuggestions());
            } else {
                suggestions.addAll(getDefaultSuggestions());
            }
        } catch (Exception e) {
            Logger.error('ContextAnalyzer.getContextualSuggestions error: ' + e.getMessage());
            suggestions.addAll(getDefaultSuggestions());
        }

        return suggestions;
    }

    /**
     * @description Determines the object type from a record ID
     * @param recordId The record ID to analyze
     * @return String representing the object API name
     */
    @AuraEnabled(cacheable=true)
    public static String getObjectFromRecordId(String recordId) {
        try {
            if (String.isBlank(recordId) || recordId.length() < 15) {
                return null;
            }

            // Get the key prefix (first 3 characters)
            String keyPrefix = recordId.substring(0, 3);

            // Check against known objects
            for (Schema.SObjectType objType : Schema.getGlobalDescribe().values()) {
                Schema.DescribeSObjectResult describeResult = objType.getDescribe();
                if (describeResult.getKeyPrefix() == keyPrefix) {
                    return describeResult.getName();
                }
            }
        } catch (Exception e) {
            Logger.error('ContextAnalyzer.getObjectFromRecordId error: ' + e.getMessage());
        }

        return null;
    }

    /**
     * @description Gets related records for context
     * @param recordId The parent record ID
     * @param objectApiName The parent object API name
     * @return Map containing lists of related records
     */
    @AuraEnabled
    public static Map<String, Object> getRelatedRecords(String recordId, String objectApiName) {
        Map<String, Object> relatedData = new Map<String, Object>();

        try {
            if (objectApiName == 'Account') {
                relatedData.put('contacts', getAccountContacts(recordId));
                relatedData.put('opportunities', getAccountOpportunities(recordId));
                relatedData.put('cases', getAccountCases(recordId));
            } else if (objectApiName == 'Contact') {
                relatedData.put('cases', getContactCases(recordId));
                relatedData.put('opportunities', getContactOpportunities(recordId));
            } else if (objectApiName == 'VRNA__Policy__c') {
                relatedData.put('account', getPolicyAccount(recordId));
            }
        } catch (Exception e) {
            Logger.error('ContextAnalyzer.getRelatedRecords error: ' + e.getMessage());
        }

        return relatedData;
    }

    // ==================== Private Helper Methods ====================

    /**
     * @description Enriches context with record data
     */
    private static void enrichWithRecordData(PageContext context) {
        try {
            Map<String, Object> recordDetails = getRecordDetails(context.recordId, context.objectApiName);
            context.recordData = recordDetails;

            // Try to get the record name
            if (recordDetails.containsKey('Name')) {
                context.recordName = (String) recordDetails.get('Name');
            }
        } catch (Exception e) {
            Logger.error('ContextAnalyzer.enrichWithRecordData error: ' + e.getMessage());
        }
    }

    /**
     * @description Builds user context string
     */
    private static String buildUserContext() {
        try {
            User currentUser = [
                SELECT Name, Profile.Name, UserRole.Name
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];

            return 'User: ' +
                currentUser.Name +
                ' | Profile: ' +
                currentUser.Profile.Name +
                (currentUser.UserRole != null ? ' | Role: ' + currentUser.UserRole.Name : '');
        } catch (Exception e) {
            return 'User: ' + UserInfo.getName();
        }
    }

    /**
     * @description Gets key fields for an object
     */
    private static List<String> getKeyFields(String objectApiName) {
        List<String> fields = new List<String>{ 'Id', 'Name' };

        if (objectApiName == 'Account') {
            fields.addAll(new List<String>{ 'Phone', 'VRNA__Email__c', 'Type', 'Industry', 'OwnerId' });
        } else if (objectApiName == 'Contact') {
            fields.addAll(new List<String>{ 'Email', 'Phone', 'AccountId', 'Title', 'OwnerId' });
        } else if (objectApiName == 'Opportunity') {
            fields.addAll(new List<String>{ 'Amount', 'StageName', 'CloseDate', 'AccountId', 'OwnerId' });
        } else if (objectApiName == 'VRNA__Policy__c') {
            fields.addAll(
                new List<String>{ 'VRNA__Policy_Number__c', 'VRNA__Status__c', 'VRNA__Account__c', 'OwnerId' }
            );
        } else if (objectApiName == 'Case') {
            fields.addAll(new List<String>{ 'CaseNumber', 'Status', 'Subject', 'AccountId', 'ContactId', 'OwnerId' });
        }

        return fields;
    }

    /**
     * @description Gets available actions based on context
     */
    private static List<String> getAvailableActions(PageContext context) {
        List<String> actions = new List<String>();

        if (context.pageType == 'recordPage') {
            actions.add('View Details');
            actions.add('Edit Record');

            if (context.objectApiName == 'Account') {
                actions.add('Create Contact');
                actions.add('Create Opportunity');
                actions.add('View Policies');
            } else if (context.objectApiName == 'Contact') {
                actions.add('Send Email');
                actions.add('Log a Call');
            } else if (context.objectApiName == 'VRNA__Policy__c') {
                actions.add('View Account');
                actions.add('Create Service Request');
            }
        }

        actions.add('Search Records');
        actions.add('Get Help');

        return actions;
    }

    /**
     * @description Gets suggestions for record pages
     */
    private static List<String> getRecordPageSuggestions(PageContext context) {
        List<String> suggestions = new List<String>();

        if (context.objectApiName == 'Account') {
            suggestions.add('Show me contacts for this account');
            suggestions.add('What policies does this account have?');
            suggestions.add('Create a new opportunity');
        } else if (context.objectApiName == 'Contact') {
            suggestions.add('Show account details');
            suggestions.add('What opportunities involve this contact?');
            suggestions.add('Help me send an email');
        } else if (context.objectApiName == 'VRNA__Policy__c') {
            suggestions.add('Show policy details');
            suggestions.add('Who is the account for this policy?');
            suggestions.add('What other policies does this customer have?');
        } else if (context.objectApiName == 'Opportunity') {
            suggestions.add('Show account details');
            suggestions.add('What stage is this opportunity in?');
            suggestions.add('How do I update the stage?');
        }

        return suggestions;
    }

    /**
     * @description Gets suggestions for list pages
     */
    private static List<String> getListPageSuggestions(PageContext context) {
        List<String> suggestions = new List<String>();

        suggestions.add('How do I filter this list?');
        suggestions.add('Create a new ' + (context.objectApiName != null ? context.objectApiName : 'record'));
        suggestions.add('Export this list');
        suggestions.add('Show me my records only');

        return suggestions;
    }

    /**
     * @description Gets suggestions for home page
     */
    private static List<String> getHomePageSuggestions() {
        return new List<String>{
            'Show my open opportunities',
            'What tasks do I have due today?',
            'Show recent accounts',
            'Navigate to policies',
            'Help me create a new case'
        };
    }

    /**
     * @description Gets default suggestions
     */
    private static List<String> getDefaultSuggestions() {
        return new List<String>{
            'Search for a record',
            'Show my open tasks',
            'Help with navigation',
            'What can you help me with?'
        };
    }

    /**
     * @description Safely gets a string value from a map
     */
    private static String getStringValue(Map<String, Object> data, String key) {
        if (data.containsKey(key) && data.get(key) != null) {
            return String.valueOf(data.get(key));
        }
        return null;
    }

    // ==================== Related Record Query Methods ====================

    private static List<Map<String, Object>> getAccountContacts(String accountId) {
        List<Map<String, Object>> contacts = new List<Map<String, Object>>();
        for (Contact c : [SELECT Id, Name, Email, Phone FROM Contact WHERE AccountId = :accountId LIMIT 5]) {
            contacts.add(
                new Map<String, Object>{ 'id' => c.Id, 'name' => c.Name, 'email' => c.Email, 'phone' => c.Phone }
            );
        }
        return contacts;
    }

    private static List<Map<String, Object>> getAccountOpportunities(String accountId) {
        List<Map<String, Object>> opps = new List<Map<String, Object>>();
        for (Opportunity o : [
            SELECT Id, Name, Amount, StageName
            FROM Opportunity
            WHERE AccountId = :accountId AND IsClosed = FALSE
            LIMIT 5
        ]) {
            opps.add(
                new Map<String, Object>{ 'id' => o.Id, 'name' => o.Name, 'amount' => o.Amount, 'stage' => o.StageName }
            );
        }
        return opps;
    }

    private static List<Map<String, Object>> getAccountCases(String accountId) {
        List<Map<String, Object>> cases = new List<Map<String, Object>>();
        for (Case c : [
            SELECT Id, CaseNumber, Subject, Status
            FROM Case
            WHERE AccountId = :accountId AND IsClosed = FALSE
            LIMIT 5
        ]) {
            cases.add(
                new Map<String, Object>{
                    'id' => c.Id,
                    'caseNumber' => c.CaseNumber,
                    'subject' => c.Subject,
                    'status' => c.Status
                }
            );
        }
        return cases;
    }

    private static List<Map<String, Object>> getContactCases(String contactId) {
        List<Map<String, Object>> cases = new List<Map<String, Object>>();
        for (Case c : [
            SELECT Id, CaseNumber, Subject, Status
            FROM Case
            WHERE ContactId = :contactId AND IsClosed = FALSE
            LIMIT 5
        ]) {
            cases.add(
                new Map<String, Object>{
                    'id' => c.Id,
                    'caseNumber' => c.CaseNumber,
                    'subject' => c.Subject,
                    'status' => c.Status
                }
            );
        }
        return cases;
    }

    private static List<Map<String, Object>> getContactOpportunities(String contactId) {
        List<Map<String, Object>> opps = new List<Map<String, Object>>();
        for (OpportunityContactRole ocr : [
            SELECT Opportunity.Id, Opportunity.Name, Opportunity.Amount, Opportunity.StageName
            FROM OpportunityContactRole
            WHERE ContactId = :contactId AND Opportunity.IsClosed = FALSE
            LIMIT 5
        ]) {
            opps.add(
                new Map<String, Object>{
                    'id' => ocr.Opportunity.Id,
                    'name' => ocr.Opportunity.Name,
                    'amount' => ocr.Opportunity.Amount,
                    'stage' => ocr.Opportunity.StageName
                }
            );
        }
        return opps;
    }

    private static Map<String, Object> getPolicyAccount(String policyId) {
        Map<String, Object> accountData = new Map<String, Object>();
        List<VRNA__Policy__c> policies = [
            SELECT VRNA__Account__c, VRNA__Account__r.Name, VRNA__Account__r.Phone
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        if (!policies.isEmpty() && policies[0].VRNA__Account__c != null) {
            accountData.put('id', policies[0].VRNA__Account__c);
            accountData.put('name', policies[0].VRNA__Account__r.Name);
            accountData.put('phone', policies[0].VRNA__Account__r.Phone);
        }

        return accountData;
    }
}
