import { createElement } from 'lwc';
import ChatbotWindow from 'c/chatbotWindow';
import sendMessage from '@salesforce/apex/ChatbotController.sendMessage';
import getMessageHistory from '@salesforce/apex/ChatbotController.getMessageHistory';
import getUserInfo from '@salesforce/apex/ChatbotController.getUserInfo';
import getQuickActions from '@salesforce/apex/ChatbotController.getQuickActions';
import generateNewSession from '@salesforce/apex/ChatbotController.generateNewSession';
import getContextualSuggestions from '@salesforce/apex/ContextAnalyzer.getContextualSuggestions';

// Mock Apex methods
jest.mock(
    '@salesforce/apex/ChatbotController.sendMessage',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/ChatbotController.getMessageHistory',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/ChatbotController.getUserInfo',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/ChatbotController.getQuickActions',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/ChatbotController.generateNewSession',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/ChatbotController.clearHistory',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/ContextAnalyzer.getContextualSuggestions',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

describe('c-chatbot-window', () => {
    beforeEach(() => {
        // Reset mocks
        sendMessage.mockResolvedValue({
            success: true,
            message: 'Bot response',
            intent: 'General Question',
            timestamp: Date.now()
        });
        getMessageHistory.mockResolvedValue([]);
        getUserInfo.mockResolvedValue({
            id: '005000000000000',
            name: 'Test User',
            firstName: 'Test',
            email: 'test@example.com'
        });
        getQuickActions.mockResolvedValue([]);
        generateNewSession.mockResolvedValue('test-session-id');
        getContextualSuggestions.mockResolvedValue([
            'What can you help me with?',
            'Show my tasks'
        ]);
    });

    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('renders welcome message when no messages exist', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        await Promise.resolve();

        const welcomeContainer = element.shadowRoot.querySelector('.welcome-container');
        expect(welcomeContainer).not.toBeNull();
    });

    it('displays suggestion chips on welcome screen', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        // Wait for async operations
        await Promise.resolve();
        await Promise.resolve();

        const suggestionChips = element.shadowRoot.querySelectorAll('.suggestion-chip');
        expect(suggestionChips.length).toBeGreaterThan(0);
    });

    it('shows correct connection status', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        await Promise.resolve();

        const status = element.shadowRoot.querySelector('.header-status');
        expect(status).not.toBeNull();
        expect(status.textContent).toBe('Online');
    });

    it('dispatches close event when close button is clicked', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        const handler = jest.fn();
        element.addEventListener('close', handler);

        await Promise.resolve();

        const closeButton = element.shadowRoot.querySelector(
            'lightning-button-icon[alternative-text="Close"]'
        );
        expect(closeButton).not.toBeNull();
        closeButton.click();

        expect(handler).toHaveBeenCalled();
    });

    it('dispatches minimize event when minimize button is clicked', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        const handler = jest.fn();
        element.addEventListener('minimize', handler);

        await Promise.resolve();

        const minimizeButton = element.shadowRoot.querySelector(
            'lightning-button-icon[alternative-text="Minimize"]'
        );
        expect(minimizeButton).not.toBeNull();
        minimizeButton.click();

        expect(handler).toHaveBeenCalled();
    });

    it('has input area with textarea and send button', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        await Promise.resolve();

        const textarea = element.shadowRoot.querySelector('.chat-input');
        const sendButton = element.shadowRoot.querySelector('.send-button');

        expect(textarea).not.toBeNull();
        expect(sendButton).not.toBeNull();
    });

    it('disables send button when input is empty', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        await Promise.resolve();

        const sendButton = element.shadowRoot.querySelector('.send-button');
        expect(sendButton.disabled).toBe(true);
    });

    it('applies minimized class when isMinimized is true', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        element.isMinimized = true;
        document.body.appendChild(element);

        await Promise.resolve();

        const window = element.shadowRoot.querySelector('.chat-window');
        expect(window.classList.contains('minimized')).toBe(true);
    });

    it('exposes focusInput API method', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        await Promise.resolve();

        expect(typeof element.focusInput).toBe('function');
        element.focusInput();
    });

    it('exposes sendProgrammaticMessage API method', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        await Promise.resolve();

        expect(typeof element.sendProgrammaticMessage).toBe('function');
    });

    it('has a clear history button', async () => {
        const element = createElement('c-chatbot-window', {
            is: ChatbotWindow
        });
        element.isOpen = true;
        document.body.appendChild(element);

        await Promise.resolve();

        const clearButton = element.shadowRoot.querySelector('.clear-history-btn');
        expect(clearButton).not.toBeNull();
    });
});
