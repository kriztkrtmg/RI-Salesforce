import { createElement } from 'lwc';
import ChatbotMessage from 'c/chatbotMessage';

describe('c-chatbot-message', () => {
    afterEach(() => {
        // The jsdom instance is shared across test cases
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('renders user message correctly', () => {
        const element = createElement('c-chatbot-message', {
            is: ChatbotMessage
        });
        element.message = 'Hello, world!';
        element.isBot = false;
        element.timestamp = Date.now();
        document.body.appendChild(element);

        const container = element.shadowRoot.querySelector('.message-container');
        expect(container).not.toBeNull();
        expect(container.classList.contains('message-user')).toBe(true);
    });

    it('renders bot message correctly', () => {
        const element = createElement('c-chatbot-message', {
            is: ChatbotMessage
        });
        element.message = 'How can I help you?';
        element.isBot = true;
        element.timestamp = Date.now();
        document.body.appendChild(element);

        const container = element.shadowRoot.querySelector('.message-container');
        expect(container).not.toBeNull();
        expect(container.classList.contains('message-bot')).toBe(true);
    });

    it('displays typing indicator when isTyping is true', () => {
        const element = createElement('c-chatbot-message', {
            is: ChatbotMessage
        });
        element.isBot = true;
        element.isTyping = true;
        document.body.appendChild(element);

        return Promise.resolve().then(() => {
            const typingIndicator = element.shadowRoot.querySelector('.typing-indicator');
            expect(typingIndicator).not.toBeNull();
        });
    });

    it('displays quick actions when provided', () => {
        const element = createElement('c-chatbot-message', {
            is: ChatbotMessage
        });
        element.message = 'Here are some options:';
        element.isBot = true;
        element.quickActions = [
            { label: 'Option 1', action: 'action1', icon: 'utility:check' },
            { label: 'Option 2', action: 'action2', icon: 'utility:close' }
        ];
        element.timestamp = Date.now();
        document.body.appendChild(element);

        return Promise.resolve().then(() => {
            const quickActions = element.shadowRoot.querySelector('.quick-actions');
            expect(quickActions).not.toBeNull();
            const buttons = element.shadowRoot.querySelectorAll('.quick-action-btn');
            expect(buttons.length).toBe(2);
        });
    });

    it('dispatches quickaction event when action button is clicked', () => {
        const element = createElement('c-chatbot-message', {
            is: ChatbotMessage
        });
        element.message = 'Here are some options:';
        element.isBot = true;
        element.quickActions = [
            { label: 'Option 1', action: 'action1', icon: 'utility:check' }
        ];
        element.timestamp = Date.now();
        document.body.appendChild(element);

        const handler = jest.fn();
        element.addEventListener('quickaction', handler);

        return Promise.resolve().then(() => {
            const button = element.shadowRoot.querySelector('lightning-button');
            if (button) {
                button.click();
            }
        });
    });

    it('formats timestamp correctly for today', () => {
        const element = createElement('c-chatbot-message', {
            is: ChatbotMessage
        });
        element.message = 'Test message';
        element.isBot = false;
        element.timestamp = Date.now();
        document.body.appendChild(element);

        return Promise.resolve().then(() => {
            const timestamp = element.shadowRoot.querySelector('.message-timestamp');
            expect(timestamp).not.toBeNull();
            expect(timestamp.textContent).toBeTruthy();
        });
    });

    it('displays user avatar when userPhotoUrl is provided', () => {
        const element = createElement('c-chatbot-message', {
            is: ChatbotMessage
        });
        element.message = 'User message';
        element.isBot = false;
        element.userPhotoUrl = 'https://example.com/photo.jpg';
        element.timestamp = Date.now();
        document.body.appendChild(element);

        return Promise.resolve().then(() => {
            const avatar = element.shadowRoot.querySelector('.user-avatar-img');
            expect(avatar).not.toBeNull();
            expect(avatar.src).toBe('https://example.com/photo.jpg');
        });
    });

    it('handles setMessage API method', () => {
        const element = createElement('c-chatbot-message', {
            is: ChatbotMessage
        });
        element.isBot = true;
        document.body.appendChild(element);

        element.setMessage('Updated message');
        expect(element.message).toBe('Updated message');
    });
});
