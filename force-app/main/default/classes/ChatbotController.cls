/**
 * @description Controller class for the Salesforce Chatbot LWC components.
 *              Provides @AuraEnabled methods for chat operations including
 *              sending messages, retrieving history, and managing sessions.
 * @author Renegade Insurance
 * @date 2024
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class ChatbotController {
    /**
     * @description Wrapper class for chat response data
     */
    public class ChatResponse {
        @AuraEnabled
        public String message { get; set; }
        @AuraEnabled
        public String intent { get; set; }
        @AuraEnabled
        public Boolean success { get; set; }
        @AuraEnabled
        public String errorMessage { get; set; }
        @AuraEnabled
        public List<QuickAction> suggestedActions { get; set; }
        @AuraEnabled
        public Long timestamp { get; set; }

        public ChatResponse() {
            this.success = true;
            this.timestamp = System.currentTimeMillis();
            this.suggestedActions = new List<QuickAction>();
        }
    }

    /**
     * @description Wrapper class for quick action buttons
     */
    public class QuickAction {
        @AuraEnabled
        public String label { get; set; }
        @AuraEnabled
        public String action { get; set; }
        @AuraEnabled
        public String icon { get; set; }
        @AuraEnabled
        public String type { get; set; }
        @AuraEnabled
        public Map<String, Object> params { get; set; }

        public QuickAction(String label, String action, String icon, String type) {
            this.label = label;
            this.action = action;
            this.icon = icon;
            this.type = type;
            this.params = new Map<String, Object>();
        }
    }

    /**
     * @description Sends a message to the chatbot and returns the response
     * @param message The user's message
     * @param context JSON string containing page context information
     * @param sessionId The current chat session ID
     * @return ChatResponse containing the bot's response and metadata
     */
    @AuraEnabled
    public static ChatResponse sendMessage(String message, String context, String sessionId) {
        ChatResponse response = new ChatResponse();

        try {
            // Validate input
            if (String.isBlank(message)) {
                response.success = false;
                response.errorMessage = 'Message cannot be empty';
                return response;
            }

            // Sanitize input
            message = sanitizeInput(message);

            // Parse context
            Map<String, Object> contextMap = new Map<String, Object>();
            if (String.isNotBlank(context)) {
                try {
                    contextMap = (Map<String, Object>) JSON.deserializeUntyped(context);
                } catch (Exception e) {
                    // Context parsing failed, continue without context
                    contextMap = new Map<String, Object>();
                }
            }

            // Get session ID or generate new one
            if (String.isBlank(sessionId)) {
                sessionId = generateSessionId();
            }

            // Process message through ChatbotService
            ChatbotService.ChatResult result = ChatbotService.processMessage(message, contextMap);

            response.message = result.response;
            response.intent = result.intent;
            response.suggestedActions = result.suggestedActions;

            // Save to history
            saveToHistory(message, response.message, context, sessionId, response.intent);
        } catch (Exception e) {
            response.success = false;
            response.errorMessage = 'An error occurred: ' + e.getMessage();
            Logger.error(
                'ChatbotController.sendMessage error: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString()
            );
        }

        return response;
    }

    /**
     * @description Retrieves chat history for the current user
     * @param limitRecords Maximum number of records to retrieve
     * @param sessionId Optional session ID to filter by
     * @return List of Chat_History__c records
     */
    @AuraEnabled(cacheable=true)
    public static List<Chat_History__c> getMessageHistory(Integer limitRecords, String sessionId) {
        if (limitRecords == null || limitRecords <= 0) {
            limitRecords = 50;
        }
        if (limitRecords > 200) {
            limitRecords = 200;
        }

        String userId = UserInfo.getUserId();

        if (String.isNotBlank(sessionId)) {
            return [
                SELECT Id, Message__c, Response__c, Context__c, Timestamp__c, Session_ID__c, Intent__c, CreatedDate
                FROM Chat_History__c
                WHERE User__c = :userId AND Session_ID__c = :sessionId
                ORDER BY Timestamp__c ASC
                LIMIT :limitRecords
            ];
        }

        return [
            SELECT Id, Message__c, Response__c, Context__c, Timestamp__c, Session_ID__c, Intent__c, CreatedDate
            FROM Chat_History__c
            WHERE User__c = :userId
            ORDER BY Timestamp__c DESC
            LIMIT :limitRecords
        ];
    }

    /**
     * @description Clears chat history for the current user
     * @param sessionId Optional session ID to clear only that session
     * @return Boolean indicating success
     */
    @AuraEnabled
    public static Boolean clearHistory(String sessionId) {
        try {
            String userId = UserInfo.getUserId();
            List<Chat_History__c> recordsToDelete;

            if (String.isNotBlank(sessionId)) {
                recordsToDelete = [
                    SELECT Id
                    FROM Chat_History__c
                    WHERE User__c = :userId AND Session_ID__c = :sessionId
                ];
            } else {
                recordsToDelete = [
                    SELECT Id
                    FROM Chat_History__c
                    WHERE User__c = :userId
                ];
            }

            if (!recordsToDelete.isEmpty()) {
                delete recordsToDelete;
            }

            return true;
        } catch (Exception e) {
            Logger.error('ChatbotController.clearHistory error: ' + e.getMessage());
            throw new AuraHandledException('Failed to clear history: ' + e.getMessage());
        }
    }

    /**
     * @description Gets context-aware quick actions based on current page
     * @param pageContext JSON string containing page context
     * @return List of QuickAction objects
     */
    @AuraEnabled(cacheable=true)
    public static List<QuickAction> getQuickActions(String pageContext) {
        List<QuickAction> actions = new List<QuickAction>();

        try {
            Map<String, Object> context = new Map<String, Object>();
            if (String.isNotBlank(pageContext)) {
                context = (Map<String, Object>) JSON.deserializeUntyped(pageContext);
            }

            String pageType = (String) context.get('pageType');
            String objectApiName = (String) context.get('objectApiName');

            // Always add general actions
            actions.add(new QuickAction('Help', 'help', 'utility:help', 'message'));
            actions.add(new QuickAction('Search Records', 'search', 'utility:search', 'message'));

            // Add context-specific actions
            if (pageType == 'recordPage' && String.isNotBlank(objectApiName)) {
                actions.addAll(getRecordPageActions(objectApiName, context));
            } else if (pageType == 'listPage') {
                actions.addAll(getListPageActions(objectApiName));
            } else if (pageType == 'homePage') {
                actions.addAll(getHomePageActions());
            }
        } catch (Exception e) {
            Logger.error('ChatbotController.getQuickActions error: ' + e.getMessage());
        }

        return actions;
    }

    /**
     * @description Gets user information for personalization
     * @return Map containing user details
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getUserInfo() {
        Map<String, Object> userInfoMap = new Map<String, Object>();

        try {
            Id currentUserId = UserInfo.getUserId();
            User currentUser = [
                SELECT Id, Name, FirstName, LastName, Email, Profile.Name, SmallPhotoUrl, TimeZoneSidKey
                FROM User
                WHERE Id = :currentUserId
                LIMIT 1
            ];

            userInfoMap.put('id', currentUser.Id);
            userInfoMap.put('name', currentUser.Name);
            userInfoMap.put('firstName', currentUser.FirstName);
            userInfoMap.put('email', currentUser.Email);
            userInfoMap.put('profileName', currentUser.Profile.Name);
            userInfoMap.put('photoUrl', currentUser.SmallPhotoUrl);
            userInfoMap.put('timezone', currentUser.TimeZoneSidKey);
        } catch (Exception e) {
            Logger.error('ChatbotController.getUserInfo error: ' + e.getMessage());
        }

        return userInfoMap;
    }

    /**
     * @description Generates a new session ID
     * @return String session ID
     */
    @AuraEnabled
    public static String generateNewSession() {
        return generateSessionId();
    }

    // ==================== Private Helper Methods ====================

    /**
     * @description Saves a chat interaction to history
     */
    private static void saveToHistory(
        String message,
        String response,
        String context,
        String sessionId,
        String intent
    ) {
        try {
            Chat_History__c history = new Chat_History__c(
                User__c = UserInfo.getUserId(),
                Message__c = message,
                Response__c = response,
                Context__c = context,
                Session_ID__c = sessionId,
                Timestamp__c = DateTime.now(),
                Intent__c = intent
            );

            insert history;
        } catch (Exception e) {
            Logger.error('ChatbotController.saveToHistory error: ' + e.getMessage());
        }
    }

    /**
     * @description Generates a unique session ID
     */
    private static String generateSessionId() {
        Blob b = Crypto.generateAesKey(128);
        String h = EncodingUtil.convertToHex(b);
        return h.substring(0, 32);
    }

    /**
     * @description Sanitizes user input to prevent XSS and injection
     */
    private static String sanitizeInput(String input) {
        if (String.isBlank(input)) {
            return input;
        }
        // Remove HTML tags
        input = input.stripHtmlTags();
        // Limit length
        if (input.length() > 4000) {
            input = input.substring(0, 4000);
        }
        return input.trim();
    }

    /**
     * @description Gets quick actions for record pages
     */
    private static List<QuickAction> getRecordPageActions(String objectApiName, Map<String, Object> context) {
        List<QuickAction> actions = new List<QuickAction>();

        if (objectApiName == 'Account') {
            actions.add(new QuickAction('Show Policies', 'show_policies', 'standard:policy', 'query'));
            actions.add(new QuickAction('Show Contacts', 'show_contacts', 'standard:contact', 'query'));
            actions.add(new QuickAction('Create Opportunity', 'create_opportunity', 'standard:opportunity', 'action'));
        } else if (objectApiName == 'VRNA__Policy__c' || objectApiName == 'Policy') {
            actions.add(new QuickAction('Show Claims', 'show_claims', 'standard:case', 'query'));
            actions.add(new QuickAction('Policy Details', 'policy_details', 'standard:document', 'message'));
            actions.add(
                new QuickAction(
                    'Create Service Request',
                    'create_service_request',
                    'standard:service_request',
                    'action'
                )
            );
        } else if (objectApiName == 'Contact') {
            actions.add(new QuickAction('Show Account', 'show_account', 'standard:account', 'navigation'));
            actions.add(new QuickAction('Send Email', 'send_email', 'utility:email', 'action'));
        } else if (objectApiName == 'Opportunity') {
            actions.add(new QuickAction('Show Account', 'show_account', 'standard:account', 'navigation'));
            actions.add(new QuickAction('Create Quote', 'create_quote', 'standard:quotes', 'action'));
        }

        return actions;
    }

    /**
     * @description Gets quick actions for list pages
     */
    private static List<QuickAction> getListPageActions(String objectApiName) {
        List<QuickAction> actions = new List<QuickAction>();

        actions.add(new QuickAction('Filter Results', 'filter', 'utility:filterList', 'message'));
        actions.add(new QuickAction('Export Data', 'export', 'utility:download', 'message'));

        if (objectApiName == 'Account') {
            actions.add(new QuickAction('New Account', 'new_account', 'utility:add', 'action'));
        } else if (objectApiName == 'Contact') {
            actions.add(new QuickAction('New Contact', 'new_contact', 'utility:add', 'action'));
        }

        return actions;
    }

    /**
     * @description Gets quick actions for home page
     */
    private static List<QuickAction> getHomePageActions() {
        List<QuickAction> actions = new List<QuickAction>();

        actions.add(new QuickAction('Recent Opportunities', 'recent_opportunities', 'standard:opportunity', 'query'));
        actions.add(new QuickAction('My Tasks', 'my_tasks', 'standard:task', 'query'));
        actions.add(new QuickAction('Recent Policies', 'recent_policies', 'standard:policy', 'query'));
        actions.add(new QuickAction('Create Case', 'create_case', 'standard:case', 'action'));

        return actions;
    }
}
