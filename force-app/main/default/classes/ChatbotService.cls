/**
 * @description Service class for processing chatbot messages, integrating with
 *              external AI APIs, and handling intent classification.
 * @author Renegade Insurance
 * @date 2024
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class ChatbotService {
    // Cache for configuration
    private static Chatbot_Config__mdt cachedConfig;

    /**
     * @description Wrapper class for AI processing results
     */
    public class ChatResult {
        public String response { get; set; }
        public String intent { get; set; }
        public Boolean success { get; set; }
        public List<ChatbotController.QuickAction> suggestedActions { get; set; }

        public ChatResult() {
            this.success = true;
            this.suggestedActions = new List<ChatbotController.QuickAction>();
        }
    }

    /**
     * @description Processes an incoming message and returns a response
     * @param message The user's message
     * @param context Map containing page context information
     * @return ChatResult with response and metadata
     */
    public static ChatResult processMessage(String message, Map<String, Object> context) {
        ChatResult result = new ChatResult();

        try {
            // Classify intent
            result.intent = classifyIntent(message);

            // Handle based on intent
            switch on result.intent {
                when 'Record Lookup' {
                    result = handleRecordLookup(message, context);
                }
                when 'Navigation' {
                    result = handleNavigation(message, context);
                }
                when 'Help Request' {
                    result = handleHelpRequest(message, context);
                }
                when 'Data Query' {
                    result = handleDataQuery(message, context);
                }
                when 'Action Request' {
                    result = handleActionRequest(message, context);
                }
                when else {
                    // General question - use AI
                    result = callExternalAI(message, context);
                }
            }

            // Add suggested actions based on response
            result.suggestedActions = getSuggestedActions(result.intent, context);
        } catch (Exception e) {
            result.success = false;
            result.response = 'I apologize, but I encountered an error processing your request. Please try again or contact support.';
            Logger.error(
                'ChatbotService.processMessage error: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString()
            );
        }

        return result;
    }

    /**
     * @description Classifies the intent of a user message
     * @param message The user's message
     * @return String representing the classified intent
     */
    public static String classifyIntent(String message) {
        if (String.isBlank(message)) {
            return 'Unknown';
        }

        String lowerMessage = message.toLowerCase();

        // Record lookup patterns
        if (
            containsAny(
                lowerMessage,
                new List<String>{ 'find', 'show me', 'lookup', 'search for', 'get record', 'where is' }
            )
        ) {
            return 'Record Lookup';
        }

        // Navigation patterns
        if (
            containsAny(
                lowerMessage,
                new List<String>{ 'go to', 'navigate to', 'open', 'take me to', 'how do i get to' }
            )
        ) {
            return 'Navigation';
        }

        // Help patterns
        if (
            containsAny(
                lowerMessage,
                new List<String>{ 'help', 'how do i', 'how to', 'what is', 'explain', 'tutorial' }
            )
        ) {
            return 'Help Request';
        }

        // Data query patterns
        if (
            containsAny(
                lowerMessage,
                new List<String>{ 'how many', 'count', 'total', 'sum', 'average', 'list all', 'recent' }
            )
        ) {
            return 'Data Query';
        }

        // Action request patterns
        if (
            containsAny(
                lowerMessage,
                new List<String>{ 'create', 'new', 'add', 'update', 'delete', 'send email', 'make' }
            )
        ) {
            return 'Action Request';
        }

        return 'General Question';
    }

    /**
     * @description Handles record lookup requests
     */
    private static ChatResult handleRecordLookup(String message, Map<String, Object> context) {
        ChatResult result = new ChatResult();
        result.intent = 'Record Lookup';

        // Extract search terms
        String searchTerm = extractSearchTerm(message);

        if (String.isNotBlank(searchTerm)) {
            // Perform SOSL search
            List<List<SObject>> searchResults = [
                FIND :searchTerm
                IN ALL FIELDS
                RETURNING
                    Account(Id, Name, Phone, VRNA__Email__c LIMIT 5),
                    Contact(Id, Name, Email, Phone LIMIT 5),
                    VRNA__Policy__c(Id, Name, VRNA__Policy_Number__c LIMIT 5)
            ];

            result.response = formatSearchResults(searchResults, searchTerm);
        } else {
            result.response = 'I can help you find records. What would you like to search for? You can search for accounts, contacts, or policies by name.';
        }

        return result;
    }

    /**
     * @description Handles navigation requests
     */
    private static ChatResult handleNavigation(String message, Map<String, Object> context) {
        ChatResult result = new ChatResult();
        result.intent = 'Navigation';

        String lowerMessage = message.toLowerCase();

        if (lowerMessage.contains('account')) {
            result.response = 'To view accounts, go to the App Launcher (9 dots icon) and search for "Accounts", or click on the Accounts tab in your navigation bar.';
        } else if (lowerMessage.contains('contact')) {
            result.response = 'To view contacts, go to the App Launcher and search for "Contacts", or click on the Contacts tab in your navigation bar.';
        } else if (lowerMessage.contains('polic')) {
            result.response = 'To view policies, go to the App Launcher and search for "Policies", or click on the Policies tab. You can also access policies from an Account record.';
        } else if (lowerMessage.contains('report')) {
            result.response = 'To access reports, go to the App Launcher and search for "Reports", or click on the Reports tab. You can run existing reports or create new ones.';
        } else if (lowerMessage.contains('dashboard')) {
            result.response = 'To view dashboards, go to the App Launcher and search for "Dashboards". Your personalized dashboards will be listed there.';
        } else if (lowerMessage.contains('setting')) {
            result.response = 'To access settings, click on the gear icon in the top right corner. You can access Setup, App Settings, and more from there.';
        } else {
            result.response = 'I can help you navigate. Which area would you like to access? Common options include: Accounts, Contacts, Policies, Reports, or Dashboards.';
        }

        return result;
    }

    /**
     * @description Handles help requests
     */
    private static ChatResult handleHelpRequest(String message, Map<String, Object> context) {
        ChatResult result = new ChatResult();
        result.intent = 'Help Request';

        String lowerMessage = message.toLowerCase();

        if (lowerMessage.contains('create') && lowerMessage.contains('account')) {
            result.response = 'To create a new account:\n1. Click the Accounts tab\n2. Click the "New" button\n3. Fill in the required fields (Account Name, Type, etc.)\n4. Click Save\n\nWould you like me to guide you through any specific fields?';
        } else if (lowerMessage.contains('create') && lowerMessage.contains('contact')) {
            result.response = 'To create a new contact:\n1. Click the Contacts tab\n2. Click the "New" button\n3. Fill in the required fields (Name, Account, etc.)\n4. Click Save\n\nYou can also create a contact directly from an Account page using the Related Contacts section.';
        } else if (lowerMessage.contains('polic')) {
            result.response = 'For policy-related help:\n• To view a policy, search for it in the global search or navigate from the Account\n• To create a policy, go to an Account and use the related Policies section\n• Policy statuses include: Quote, Bound, Active, Cancelled, Expired\n\nWhat specific policy task do you need help with?';
        } else {
            result.response = 'I\'m here to help! Here are some things I can assist with:\n• Navigation - How to find different areas in Salesforce\n• Record Management - Creating, editing, and finding records\n• Reporting - Running and creating reports\n• Tasks & Activities - Managing your to-do items\n\nWhat would you like help with?';
        }

        return result;
    }

    /**
     * @description Handles data query requests
     */
    private static ChatResult handleDataQuery(String message, Map<String, Object> context) {
        ChatResult result = new ChatResult();
        result.intent = 'Data Query';

        String lowerMessage = message.toLowerCase();

        if (lowerMessage.contains('opportunit')) {
            Integer oppCount = [
                SELECT COUNT()
                FROM Opportunity
                WHERE OwnerId = :UserInfo.getUserId() AND IsClosed = FALSE
            ];
            result.response =
                'You have ' +
                oppCount +
                ' open opportunities. Would you like me to list them or show the most recent ones?';
        } else if (lowerMessage.contains('task')) {
            Integer taskCount = [
                SELECT COUNT()
                FROM Task
                WHERE OwnerId = :UserInfo.getUserId() AND Status != 'Completed'
            ];
            result.response = 'You have ' + taskCount + ' open tasks. Would you like me to list your upcoming tasks?';
        } else if (lowerMessage.contains('account')) {
            Integer accCount = [SELECT COUNT() FROM Account WHERE OwnerId = :UserInfo.getUserId()];
            result.response =
                'You own ' +
                accCount +
                ' accounts. Would you like to see a list of your most recently modified accounts?';
        } else if (lowerMessage.contains('polic')) {
            Integer policyCount = [SELECT COUNT() FROM VRNA__Policy__c WHERE OwnerId = :UserInfo.getUserId()];
            result.response =
                'You have ' +
                policyCount +
                ' policies in your portfolio. Would you like details on specific policy types or statuses?';
        } else {
            result.response = 'I can provide data summaries for:\n• Opportunities - Your pipeline and deals\n• Tasks - Your to-do items\n• Accounts - Your customer base\n• Policies - Your policy portfolio\n\nWhat data would you like to see?';
        }

        return result;
    }

    /**
     * @description Handles action requests
     */
    private static ChatResult handleActionRequest(String message, Map<String, Object> context) {
        ChatResult result = new ChatResult();
        result.intent = 'Action Request';

        String lowerMessage = message.toLowerCase();

        // For security reasons, we don't perform create/update/delete actions directly
        // Instead, we provide guidance
        if (lowerMessage.contains('create') || lowerMessage.contains('new')) {
            result.response = 'For security and data integrity, record creation should be done through the standard Salesforce interface. I can guide you through the process. What type of record would you like to create?';
        } else if (lowerMessage.contains('update') || lowerMessage.contains('edit')) {
            result.response = 'To update a record, navigate to the record and click the Edit button, or use inline editing on list views. Which record would you like to update?';
        } else if (lowerMessage.contains('delete')) {
            result.response = 'Deleting records requires careful consideration. Navigate to the record and use the Delete option from the dropdown menu. Note that some records may have dependencies. What record type are you looking to delete?';
        } else if (lowerMessage.contains('email') || lowerMessage.contains('send')) {
            result.response = 'To send an email:\n1. Navigate to the record (Contact, Lead, or Account)\n2. Click the Email quick action or Activity tab\n3. Compose your message and click Send\n\nWould you like help finding a specific contact to email?';
        } else {
            result.response = 'I can help you with actions like:\n• Creating records\n• Updating information\n• Sending emails\n• Logging activities\n\nWhat action would you like to perform?';
        }

        return result;
    }

    /**
     * @description Calls external AI API for general questions
     */
    private static ChatResult callExternalAI(String message, Map<String, Object> context) {
        ChatResult result = new ChatResult();
        result.intent = 'General Question';

        try {
            Chatbot_Config__mdt config = getActiveConfig();

            if (config == null || String.isBlank(config.Named_Credential__c)) {
                // Fallback response when AI is not configured
                result.response = getFallbackResponse(message);
                return result;
            }

            // Build the request
            Map<String, Object> requestBody = buildAIRequest(message, context, config);

            // Make the callout
            HttpRequest req = new HttpRequest();
            req.setEndpoint('callout:' + config.Named_Credential__c + '/v1/chat/completions');
            req.setMethod('POST');
            req.setHeader('Content-Type', 'application/json');
            req.setTimeout(30000);
            req.setBody(JSON.serialize(requestBody));

            Http http = new Http();
            HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200) {
                result.response = parseAIResponse(res.getBody());
            } else {
                Logger.error('AI API error: ' + res.getStatusCode() + ' - ' + res.getBody());
                result.response = getFallbackResponse(message);
            }
        } catch (System.CalloutException e) {
            Logger.error('ChatbotService.callExternalAI callout error: ' + e.getMessage());
            result.response = getFallbackResponse(message);
        } catch (Exception e) {
            Logger.error('ChatbotService.callExternalAI error: ' + e.getMessage());
            result.response = getFallbackResponse(message);
        }

        return result;
    }

    /**
     * @description Builds the AI API request body
     */
    private static Map<String, Object> buildAIRequest(
        String message,
        Map<String, Object> context,
        Chatbot_Config__mdt config
    ) {
        // Build system prompt with context
        String systemPrompt = config.System_Prompt__c;

        // Add context if available
        if (context != null && !context.isEmpty()) {
            String contextInfo = '\n\nCurrent page context:\n';
            if (context.containsKey('pageType')) {
                contextInfo += '- Page Type: ' + context.get('pageType') + '\n';
            }
            if (context.containsKey('objectApiName')) {
                contextInfo += '- Object: ' + context.get('objectApiName') + '\n';
            }
            if (context.containsKey('recordId')) {
                contextInfo += '- Record ID: ' + context.get('recordId') + '\n';
            }
            systemPrompt += contextInfo;
        }

        List<Map<String, String>> messages = new List<Map<String, String>>();
        messages.add(new Map<String, String>{ 'role' => 'system', 'content' => systemPrompt });
        messages.add(new Map<String, String>{ 'role' => 'user', 'content' => message });

        Map<String, Object> requestBody = new Map<String, Object>();
        requestBody.put('model', config.Model_Name__c);
        requestBody.put('messages', messages);
        requestBody.put('max_tokens', (Integer) config.Max_Tokens__c);
        requestBody.put('temperature', config.Temperature__c);

        return requestBody;
    }

    /**
     * @description Parses the AI API response
     */
    private static String parseAIResponse(String responseBody) {
        try {
            Map<String, Object> response = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            List<Object> choices = (List<Object>) response.get('choices');

            if (choices != null && !choices.isEmpty()) {
                Map<String, Object> firstChoice = (Map<String, Object>) choices[0];
                Map<String, Object> messageObj = (Map<String, Object>) firstChoice.get('message');
                return (String) messageObj.get('content');
            }
        } catch (Exception e) {
            Logger.error('ChatbotService.parseAIResponse error: ' + e.getMessage());
        }

        return 'I received a response but couldn\'t process it properly. Please try again.';
    }

    /**
     * @description Gets the active chatbot configuration
     */
    public static Chatbot_Config__mdt getActiveConfig() {
        if (cachedConfig != null) {
            return cachedConfig;
        }

        List<Chatbot_Config__mdt> configs = [
            SELECT
                DeveloperName,
                API_Endpoint__c,
                Model_Name__c,
                Max_Tokens__c,
                Temperature__c,
                System_Prompt__c,
                Is_Active__c,
                Named_Credential__c
            FROM Chatbot_Config__mdt
            WHERE Is_Active__c = TRUE
            LIMIT 1
        ];

        if (!configs.isEmpty()) {
            cachedConfig = configs[0];
        }

        return cachedConfig;
    }

    /**
     * @description Provides a fallback response when AI is unavailable
     */
    private static String getFallbackResponse(String message) {
        String lowerMessage = message.toLowerCase();

        if (lowerMessage.contains('hello') || lowerMessage.contains('hi')) {
            return 'Hello! I\'m your Salesforce Assistant. How can I help you today? You can ask me about:\n• Finding records\n• Navigating Salesforce\n• Getting help with tasks\n• Understanding your data';
        }

        if (lowerMessage.contains('thank')) {
            return 'You\'re welcome! Is there anything else I can help you with?';
        }

        return 'I\'m here to help you navigate Salesforce and find information. Try asking me to:\n• Find a specific account or contact\n• Navigate to a section\n• Explain how to perform a task\n• Show your recent opportunities or tasks';
    }

    /**
     * @description Gets suggested actions based on intent and context
     */
    private static List<ChatbotController.QuickAction> getSuggestedActions(String intent, Map<String, Object> context) {
        List<ChatbotController.QuickAction> actions = new List<ChatbotController.QuickAction>();

        if (intent == 'Record Lookup') {
            actions.add(
                new ChatbotController.QuickAction('Search Accounts', 'search_accounts', 'standard:account', 'query')
            );
            actions.add(
                new ChatbotController.QuickAction('Search Contacts', 'search_contacts', 'standard:contact', 'query')
            );
        } else if (intent == 'Data Query') {
            actions.add(
                new ChatbotController.QuickAction(
                    'My Opportunities',
                    'my_opportunities',
                    'standard:opportunity',
                    'query'
                )
            );
            actions.add(new ChatbotController.QuickAction('My Tasks', 'my_tasks', 'standard:task', 'query'));
        }

        return actions;
    }

    /**
     * @description Formats search results into a readable response
     */
    private static String formatSearchResults(List<List<SObject>> results, String searchTerm) {
        StringBuilder sb = new StringBuilder();
        sb.append('Here are the results for "' + searchTerm + '":\n\n');

        Boolean hasResults = false;

        // Process Accounts
        if (!results[0].isEmpty()) {
            hasResults = true;
            sb.append('**Accounts:**\n');
            for (SObject record : results[0]) {
                Account acc = (Account) record;
                sb.append('• ' + acc.Name);
                if (String.isNotBlank(acc.Phone)) {
                    sb.append(' - ' + acc.Phone);
                }
                sb.append('\n');
            }
            sb.append('\n');
        }

        // Process Contacts
        if (!results[1].isEmpty()) {
            hasResults = true;
            sb.append('**Contacts:**\n');
            for (SObject record : results[1]) {
                Contact con = (Contact) record;
                sb.append('• ' + con.Name);
                if (String.isNotBlank(con.Email)) {
                    sb.append(' - ' + con.Email);
                }
                sb.append('\n');
            }
            sb.append('\n');
        }

        // Process Policies
        if (!results[2].isEmpty()) {
            hasResults = true;
            sb.append('**Policies:**\n');
            for (SObject record : results[2]) {
                VRNA__Policy__c pol = (VRNA__Policy__c) record;
                sb.append('• ' + pol.Name);
                if (String.isNotBlank(pol.VRNA__Policy_Number__c)) {
                    sb.append(' (#' + pol.VRNA__Policy_Number__c + ')');
                }
                sb.append('\n');
            }
        }

        if (!hasResults) {
            return 'No results found for "' + searchTerm + '". Try a different search term or check the spelling.';
        }

        return sb.toString();
    }

    /**
     * @description Extracts search term from message
     */
    private static String extractSearchTerm(String message) {
        // Remove common prefixes
        String term = message.toLowerCase()
            .replace('find', '')
            .replace('show me', '')
            .replace('search for', '')
            .replace('lookup', '')
            .replace('get', '')
            .replace('record', '')
            .replace('where is', '')
            .trim();

        // Clean up extra spaces
        term = term.normalizeSpace();

        // Return if we have a meaningful term
        if (term.length() >= 2) {
            return term + '*'; // Add wildcard for SOSL
        }

        return null;
    }

    /**
     * @description Checks if message contains any of the given patterns
     */
    private static Boolean containsAny(String message, List<String> patterns) {
        for (String pattern : patterns) {
            if (message.contains(pattern)) {
                return true;
            }
        }
        return false;
    }

    /**
     * @description Simple StringBuilder implementation for Apex
     */
    private class StringBuilder {
        private List<String> parts;

        public StringBuilder() {
            this.parts = new List<String>();
        }

        public StringBuilder append(String s) {
            this.parts.add(s);
            return this;
        }

        public override String toString() {
            return String.join(this.parts, '');
        }
    }
}
