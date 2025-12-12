/**
 * @description Main container component for the Salesforce Chatbot.
 *              Displays a floating action button (FAB) that opens a chat window overlay.
 *              Add to any Lightning page for global chatbot access.
 * @author Renegade Insurance
 * @date 2024
 */
import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

const STORAGE_KEY_HINT_SHOWN = 'chatbot_hint_shown';

export default class ChatbotContainer extends LightningElement {
    /**
     * Whether to show the backdrop overlay when chat is open
     * @type {boolean}
     */
    @api showOverlay = false;

    /**
     * Whether to show notification badge
     * @type {boolean}
     */
    @api enableNotifications = false;

    /**
     * Position of the FAB button
     * @type {string}
     */
    @api position = 'bottom-right';

    // Tracked state
    @track isOpen = false;
    @track isMinimized = false;
    @track notificationCount = 0;
    @track showShortcutHint = false;

    // Page context
    _recordId = null;
    _objectApiName = null;
    _hasShownHint = false;

    /**
     * Wire adapter for current page reference
     */
    @wire(CurrentPageReference)
    handlePageReference(pageRef) {
        if (pageRef) {
            this._recordId = pageRef.attributes?.recordId || null;
            this._objectApiName = pageRef.attributes?.objectApiName || null;
        }
    }

    /**
     * Lifecycle hook - component connected to DOM
     */
    connectedCallback() {
        this.setupGlobalKeyListener();
        this.showInitialHint();
    }

    /**
     * Lifecycle hook - component disconnected from DOM
     */
    disconnectedCallback() {
        this.cleanupGlobalKeyListener();
    }

    // ==================== Getters ====================

    get recordId() {
        return this._recordId;
    }

    get objectApiName() {
        return this._objectApiName;
    }

    get fabContainerClass() {
        let classes = 'fab-container';
        classes += ` fab-${this.position}`;
        if (this.isOpen && !this.isMinimized) {
            classes += ' fab-active';
        }
        return classes;
    }

    get fabButtonClass() {
        let classes = 'fab-button';
        if (this.isOpen) {
            classes += ' fab-open';
        } else {
            classes += ' fab-pulse';
        }
        return classes;
    }

    get fabTooltip() {
        if (this.isOpen) {
            return 'Close Salesforce Assistant';
        }
        return 'Open Salesforce Assistant (Ctrl+Space)';
    }

    get showBackdrop() {
        return this.showOverlay && this.isOpen && !this.isMinimized;
    }

    get hasNotification() {
        return this.enableNotifications && this.notificationCount > 0 && !this.isOpen;
    }

    // ==================== Event Handlers ====================

    /**
     * Handles FAB button click
     */
    handleFabClick() {
        if (this.isMinimized) {
            this.isMinimized = false;
            this.isOpen = true;
        } else {
            this.isOpen = !this.isOpen;
        }
        this.clearNotifications();
        this.hideShortcutHint();
        this.focusChatInput();
    }

    /**
     * Handles backdrop click
     */
    handleBackdropClick() {
        this.handleClose();
    }

    /**
     * Handles minimize event from chat window
     */
    handleMinimize() {
        this.isMinimized = true;
        this.isOpen = false;
    }

    /**
     * Handles close event from chat window
     */
    handleClose() {
        this.isOpen = false;
        this.isMinimized = false;
    }

    /**
     * Handles toggle event from keyboard shortcut
     */
    handleToggle() {
        this.handleFabClick();
    }

    // ==================== Keyboard Shortcut ====================

    /**
     * Sets up global keyboard listener
     */
    setupGlobalKeyListener() {
        this._keyListener = (event) => {
            // Ctrl/Cmd + Space to toggle
            if ((event.ctrlKey || event.metaKey) && event.code === 'Space') {
                event.preventDefault();
                this.handleToggle();
            }
            // Escape to close when open
            if (event.key === 'Escape' && this.isOpen) {
                this.handleClose();
            }
        };
        document.addEventListener('keydown', this._keyListener);
    }

    /**
     * Cleans up global keyboard listener
     */
    cleanupGlobalKeyListener() {
        if (this._keyListener) {
            document.removeEventListener('keydown', this._keyListener);
        }
    }

    // ==================== Notifications ====================

    /**
     * Public method to show a notification
     * @param {number} count - Number to show in badge
     */
    @api
    showNotification(count = 1) {
        if (this.enableNotifications && !this.isOpen) {
            this.notificationCount = count;
        }
    }

    /**
     * Clears notification badge
     */
    clearNotifications() {
        this.notificationCount = 0;
    }

    // ==================== Helper Methods ====================

    /**
     * Shows initial keyboard shortcut hint
     */
    showInitialHint() {
        if (!this._hasShownHint && !this.isOpen) {
            try {
                const hintShown = sessionStorage.getItem(STORAGE_KEY_HINT_SHOWN);
                if (!hintShown) {
                    // eslint-disable-next-line @lwc/lwc/no-async-operation
                    setTimeout(() => {
                        this.showShortcutHint = true;
                        sessionStorage.setItem(STORAGE_KEY_HINT_SHOWN, 'true');
                        
                        // Hide after 5 seconds
                        // eslint-disable-next-line @lwc/lwc/no-async-operation
                        setTimeout(() => {
                            this.showShortcutHint = false;
                        }, 5000);
                    }, 2000);
                    this._hasShownHint = true;
                }
            } catch (e) {
                // Session storage not available
            }
        }
    }

    /**
     * Hides the shortcut hint
     */
    hideShortcutHint() {
        this.showShortcutHint = false;
    }

    /**
     * Focuses the chat input after opening
     */
    focusChatInput() {
        if (this.isOpen) {
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            setTimeout(() => {
                const chatWindow = this.template.querySelector('c-chatbot-window');
                if (chatWindow && typeof chatWindow.focusInput === 'function') {
                    chatWindow.focusInput();
                }
            }, 300);
        }
    }

    /**
     * Public method to open the chat programmatically
     */
    @api
    openChat() {
        this.isOpen = true;
        this.isMinimized = false;
        this.focusChatInput();
    }

    /**
     * Public method to close the chat programmatically
     */
    @api
    closeChat() {
        this.handleClose();
    }

    /**
     * Public method to send a message
     * @param {string} message - The message to send
     */
    @api
    sendMessage(message) {
        this.openChat();
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            const chatWindow = this.template.querySelector('c-chatbot-window');
            if (chatWindow && typeof chatWindow.sendProgrammaticMessage === 'function') {
                chatWindow.sendProgrammaticMessage(message);
            }
        }, 500);
    }
}
