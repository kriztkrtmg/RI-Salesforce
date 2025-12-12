/**
 * @description Main chat window component with message display and input handling.
 *              Designed to work within a Utility Bar panel.
 * @author Renegade Insurance
 * @date 2024
 */
import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import sendMessage from '@salesforce/apex/ChatbotController.sendMessage';
import getMessageHistory from '@salesforce/apex/ChatbotController.getMessageHistory';
import clearHistory from '@salesforce/apex/ChatbotController.clearHistory';
import getQuickActions from '@salesforce/apex/ChatbotController.getQuickActions';
import getUserInfo from '@salesforce/apex/ChatbotController.getUserInfo';
import generateNewSession from '@salesforce/apex/ChatbotController.generateNewSession';
import getContextualSuggestions from '@salesforce/apex/ContextAnalyzer.getContextualSuggestions';

const MAX_MESSAGE_LENGTH = 4000;
const SESSION_STORAGE_KEY = 'chatbot_session_id';

export default class ChatbotWindow extends LightningElement {
    /**
     * Whether the window is visible
     * @type {boolean}
     */
    @api isOpen = false;

    /**
     * Whether the window is minimized
     * @type {boolean}
     */
    @api isMinimized = false;

    /**
     * Current record ID (from page context)
     * @type {string}
     */
    @api recordId;

    /**
     * Current object API name
     * @type {string}
     */
    @api objectApiName;

    // Tracked properties
    @track messages = [];
    @track inputValue = '';
    @track isProcessing = false;
    @track quickActions = [];
    @track suggestions = [];
    @track userInfo = {};

    // Private properties
    _sessionId = null;
    _pageContext = {};

    // Wire adapters
    @wire(CurrentPageReference)
    handlePageReference(pageRef) {
        if (pageRef) {
            this._pageContext = {
                pageType: this.getPageType(pageRef),
                objectApiName: pageRef.attributes?.objectApiName || this.objectApiName,
                recordId: pageRef.attributes?.recordId || this.recordId,
                actionName: pageRef.attributes?.actionName
            };
            this.loadQuickActions();
            this.loadSuggestions();
        }
    }

    /**
     * Lifecycle hook - component connected to DOM
     */
    async connectedCallback() {
        await this.initializeSession();
        await this.loadUserInfo();
        await this.loadHistory();
    }

    // ==================== Getters ====================

    get windowContainerClass() {
        let classes = 'chat-window';
        if (this.isMinimized) {
            classes += ' minimized';
        }
        return classes;
    }

    get showWelcome() {
        return this.messages.length === 0 && !this.isProcessing;
    }

    get hasMessages() {
        return this.messages.length > 0;
    }

    get showQuickActions() {
        return this.quickActions.length > 0 && !this.isMinimized;
    }

    get userFirstName() {
        return this.userInfo.firstName ? `, ${this.userInfo.firstName}` : '';
    }

    get userPhotoUrl() {
        return this.userInfo.photoUrl;
    }

    get connectionStatus() {
        if (this.isProcessing) {
            return 'Thinking...';
        }
        return 'Online';
    }

    get isSendDisabled() {
        return !this.inputValue.trim() || this.isProcessing;
    }

    get characterCount() {
        const count = this.inputValue.length;
        if (count > MAX_MESSAGE_LENGTH * 0.8) {
            return `${count}/${MAX_MESSAGE_LENGTH}`;
        }
        return '';
    }

    // ==================== Initialization ====================

    async initializeSession() {
        try {
            // Try to get existing session from storage
            const storedSession = sessionStorage.getItem(SESSION_STORAGE_KEY);
            if (storedSession) {
                this._sessionId = storedSession;
            } else {
                this._sessionId = await generateNewSession();
                sessionStorage.setItem(SESSION_STORAGE_KEY, this._sessionId);
            }
        } catch (error) {
            console.error('Failed to initialize session:', error);
            this._sessionId = this.generateLocalSessionId();
        }
    }

    async loadUserInfo() {
        try {
            this.userInfo = await getUserInfo();
        } catch (error) {
            console.error('Failed to load user info:', error);
        }
    }

    async loadHistory() {
        try {
            const history = await getMessageHistory({ 
                limitRecords: 50, 
                sessionId: this._sessionId 
            });
            
            if (history && history.length > 0) {
                this.messages = history.map((record, index) => ({
                    id: record.Id || `hist-${index}`,
                    content: record.Message__c,
                    isBot: false,
                    timestamp: new Date(record.Timestamp__c).getTime()
                })).concat(history.map((record, index) => ({
                    id: `resp-${record.Id || index}`,
                    content: record.Response__c,
                    isBot: true,
                    timestamp: new Date(record.Timestamp__c).getTime() + 1
                }))).sort((a, b) => a.timestamp - b.timestamp);
                
                this.scrollToBottom();
            }
        } catch (error) {
            console.error('Failed to load history:', error);
        }
    }

    async loadQuickActions() {
        try {
            const contextJson = JSON.stringify(this._pageContext);
            this.quickActions = await getQuickActions({ pageContext: contextJson });
        } catch (error) {
            console.error('Failed to load quick actions:', error);
        }
    }

    async loadSuggestions() {
        try {
            const contextJson = JSON.stringify(this._pageContext);
            this.suggestions = await getContextualSuggestions({ pageContextJson: contextJson });
        } catch (error) {
            console.error('Failed to load suggestions:', error);
            this.suggestions = [
                'What can you help me with?',
                'Show my open tasks',
                'Find an account',
                'Navigate to reports'
            ];
        }
    }

    // ==================== Event Handlers ====================

    handleInput(event) {
        const value = event.target.value;
        if (value.length <= MAX_MESSAGE_LENGTH) {
            this.inputValue = value;
            this.autoResizeTextarea(event.target);
        }
    }

    handleKeyDown(event) {
        if (event.key === 'Enter' && !event.shiftKey) {
            event.preventDefault();
            if (!this.isSendDisabled) {
                this.handleSend();
            }
        }
    }

    async handleSend() {
        const message = this.inputValue.trim();
        if (!message || this.isProcessing) return;

        // Add user message
        const userMessageId = `user-${Date.now()}`;
        this.messages = [...this.messages, {
            id: userMessageId,
            content: message,
            isBot: false,
            timestamp: Date.now()
        }];

        // Clear input
        this.inputValue = '';
        this.resetTextareaHeight();

        // Add typing indicator
        const typingId = `typing-${Date.now()}`;
        this.messages = [...this.messages, {
            id: typingId,
            content: '',
            isBot: true,
            isTyping: true,
            timestamp: Date.now()
        }];

        this.isProcessing = true;
        this.scrollToBottom();

        try {
            const contextJson = JSON.stringify(this._pageContext);
            const response = await sendMessage({
                message: message,
                context: contextJson,
                sessionId: this._sessionId
            });

            // Remove typing indicator and add response
            this.messages = this.messages.filter(m => m.id !== typingId);
            
            if (response.success) {
                this.messages = [...this.messages, {
                    id: `bot-${Date.now()}`,
                    content: response.message,
                    isBot: true,
                    timestamp: response.timestamp || Date.now(),
                    quickActions: response.suggestedActions || []
                }];
            } else {
                this.messages = [...this.messages, {
                    id: `error-${Date.now()}`,
                    content: response.errorMessage || 'Sorry, I encountered an error. Please try again.',
                    isBot: true,
                    timestamp: Date.now()
                }];
            }

        } catch (error) {
            console.error('Send message error:', error);
            this.messages = this.messages.filter(m => m.id !== typingId);
            this.messages = [...this.messages, {
                id: `error-${Date.now()}`,
                content: 'Sorry, I couldn\'t process your message. Please try again.',
                isBot: true,
                timestamp: Date.now()
            }];
        } finally {
            this.isProcessing = false;
            this.scrollToBottom();
        }
    }

    handleSuggestionClick(event) {
        const message = event.currentTarget.dataset.message;
        this.inputValue = message;
        this.handleSend();
    }

    handleQuickActionClick(event) {
        const action = event.currentTarget.dataset.action;
        this.processQuickAction(action);
    }

    handleMessageQuickAction(event) {
        const { action } = event.detail;
        this.processQuickAction(action);
    }

    processQuickAction(action) {
        // Map action to message
        const actionMessages = {
            'help': 'What can you help me with?',
            'search': 'I want to search for a record',
            'search_accounts': 'Show me my recent accounts',
            'search_contacts': 'Show me my recent contacts',
            'my_tasks': 'What tasks do I have due?',
            'my_opportunities': 'Show my open opportunities',
            'recent_opportunities': 'Show recent opportunities',
            'recent_policies': 'Show recent policies',
            'show_policies': 'Show policies for this account',
            'show_contacts': 'Show contacts for this account',
            'create_case': 'How do I create a new case?',
            'create_opportunity': 'How do I create a new opportunity?'
        };

        const message = actionMessages[action] || `Help me with: ${action}`;
        this.inputValue = message;
        this.handleSend();
    }

    handleMinimize() {
        this.dispatchEvent(new CustomEvent('minimize'));
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    async handleClearHistory() {
        try {
            await clearHistory({ sessionId: this._sessionId });
            this.messages = [];
            // Generate new session
            this._sessionId = await generateNewSession();
            sessionStorage.setItem(SESSION_STORAGE_KEY, this._sessionId);
        } catch (error) {
            console.error('Failed to clear history:', error);
        }
    }

    handleScroll() {
        // Could implement scroll-based features here (e.g., load more history)
    }

    // ==================== Helper Methods ====================

    getPageType(pageRef) {
        if (pageRef.type === 'standard__recordPage') {
            return 'recordPage';
        } else if (pageRef.type === 'standard__objectPage') {
            return 'listPage';
        } else if (pageRef.type === 'standard__namedPage' && pageRef.attributes?.pageName === 'home') {
            return 'homePage';
        }
        return 'other';
    }

    scrollToBottom() {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            const scrollAnchor = this.template.querySelector('.scroll-anchor');
            if (scrollAnchor) {
                scrollAnchor.scrollIntoView({ behavior: 'smooth' });
            }
        }, 100);
    }

    autoResizeTextarea(textarea) {
        textarea.style.height = 'auto';
        const maxHeight = 120;
        textarea.style.height = Math.min(textarea.scrollHeight, maxHeight) + 'px';
    }

    resetTextareaHeight() {
        const textarea = this.template.querySelector('.chat-input');
        if (textarea) {
            textarea.style.height = 'auto';
        }
    }

    generateLocalSessionId() {
        return 'local-' + Date.now() + '-' + Math.random().toString(36).substr(2, 9);
    }

    /**
     * Public method to focus the input
     */
    @api
    focusInput() {
        const input = this.template.querySelector('.chat-input');
        if (input) {
            input.focus();
        }
    }

    /**
     * Public method to send a message programmatically
     * @param {string} message - The message to send
     */
    @api
    sendProgrammaticMessage(message) {
        this.inputValue = message;
        this.handleSend();
    }
}
