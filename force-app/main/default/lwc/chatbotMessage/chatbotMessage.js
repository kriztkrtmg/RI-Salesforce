/**
 * @description Reusable message bubble component for the chatbot.
 *              Displays user or bot messages with rich content support,
 *              avatars, timestamps, and quick action buttons.
 * @author Renegade Insurance
 * @date 2024
 */
import { LightningElement, api } from 'lwc';

export default class ChatbotMessage extends LightningElement {
    /**
     * Message content - can contain markdown-style formatting
     * @type {string}
     */
    @api message = '';

    /**
     * Whether this message is from the bot
     * @type {boolean}
     */
    @api isBot = false;

    /**
     * Timestamp of the message
     * @type {number}
     */
    @api timestamp;

    /**
     * Whether to show typing indicator
     * @type {boolean}
     */
    @api isTyping = false;

    /**
     * Quick action buttons to display
     * @type {Array<Object>}
     */
    @api quickActions = [];

    /**
     * User's photo URL for avatar
     * @type {string}
     */
    @api userPhotoUrl;

    /**
     * Whether the component has been rendered
     * @type {boolean}
     */
    _hasRendered = false;

    /**
     * Getter for message container CSS classes
     * @returns {string} CSS class string
     */
    get messageContainerClass() {
        let classes = 'message-container slds-grid';
        if (this.isBot) {
            classes += ' message-bot';
        } else {
            classes += ' message-user';
        }
        return classes;
    }

    /**
     * Getter to check if quick actions are available
     * @returns {boolean} True if quick actions exist
     */
    get hasQuickActions() {
        return this.isBot && this.quickActions && this.quickActions.length > 0;
    }

    /**
     * Getter for formatted timestamp
     * @returns {string} Formatted time string
     */
    get formattedTimestamp() {
        if (!this.timestamp) {
            return '';
        }
        
        const date = new Date(this.timestamp);
        const now = new Date();
        const isToday = date.toDateString() === now.toDateString();
        
        if (isToday) {
            return date.toLocaleTimeString([], { 
                hour: '2-digit', 
                minute: '2-digit' 
            });
        }
        
        return date.toLocaleDateString([], { 
            month: 'short', 
            day: 'numeric',
            hour: '2-digit', 
            minute: '2-digit' 
        });
    }

    /**
     * Lifecycle hook - after component renders
     */
    renderedCallback() {
        if (!this._hasRendered && !this.isTyping) {
            this._hasRendered = true;
            this.renderMessageContent();
        }
    }

    /**
     * Renders message content with basic markdown support
     */
    renderMessageContent() {
        const messageContainer = this.template.querySelector('.message-text');
        if (messageContainer && this.message) {
            // Convert basic markdown to HTML
            let html = this.parseMarkdown(this.message);
            // Sanitize and set HTML
            messageContainer.innerHTML = html;
        }
    }

    /**
     * Parses basic markdown syntax to HTML
     * @param {string} text - The text to parse
     * @returns {string} HTML string
     */
    parseMarkdown(text) {
        if (!text) return '';

        let html = this.escapeHtml(text);

        // Bold: **text** or __text__
        html = html.replace(/\*\*(.*?)\*\*/g, '<strong>$1</strong>');
        html = html.replace(/__(.*?)__/g, '<strong>$1</strong>');

        // Italic: *text* or _text_
        html = html.replace(/\*([^*]+)\*/g, '<em>$1</em>');
        html = html.replace(/_([^_]+)_/g, '<em>$1</em>');

        // Code: `code`
        html = html.replace(/`([^`]+)`/g, '<code class="inline-code">$1</code>');

        // Links: [text](url)
        html = html.replace(/\[([^\]]+)\]\(([^)]+)\)/g, 
            '<a href="$2" target="_blank" rel="noopener noreferrer" class="message-link">$1</a>');

        // Line breaks
        html = html.replace(/\n/g, '<br/>');

        // Bullet points: • or - at start of line
        html = html.replace(/^[•\-]\s+(.+)$/gm, '<li>$1</li>');
        html = html.replace(/(<li>.*<\/li>)/s, '<ul class="message-list">$1</ul>');

        // Numbered lists: 1. at start of line
        html = html.replace(/^\d+\.\s+(.+)$/gm, '<li>$1</li>');

        return html;
    }

    /**
     * Escapes HTML special characters
     * @param {string} text - Text to escape
     * @returns {string} Escaped text
     */
    escapeHtml(text) {
        const div = document.createElement('div');
        div.textContent = text;
        return div.innerHTML;
    }

    /**
     * Handles quick action button click
     * @param {Event} event - Click event
     */
    handleQuickAction(event) {
        const action = event.currentTarget.dataset.action;
        const selectedAction = this.quickActions.find(a => a.action === action);
        
        this.dispatchEvent(new CustomEvent('quickaction', {
            detail: {
                action: action,
                actionData: selectedAction
            },
            bubbles: true,
            composed: true
        }));
    }

    /**
     * Public method to update message when typing is complete
     * @param {string} message - The message to display
     */
    @api
    setMessage(message) {
        this.message = message;
        this._hasRendered = false;
    }
}
