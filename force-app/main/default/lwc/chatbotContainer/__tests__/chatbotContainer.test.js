import { createElement } from 'lwc';
import ChatbotContainer from 'c/chatbotContainer';

describe('c-chatbot-container', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        sessionStorage.clear();
    });

    it('renders chat window directly in utility panel', () => {
        const element = createElement('c-chatbot-container', {
            is: ChatbotContainer
        });
        document.body.appendChild(element);

        const chatWindow = element.shadowRoot.querySelector('c-chatbot-window');
        expect(chatWindow).not.toBeNull();
    });

    it('renders utility panel container', () => {
        const element = createElement('c-chatbot-container', {
            is: ChatbotContainer
        });
        document.body.appendChild(element);

        const panel = element.shadowRoot.querySelector('.chatbot-utility-panel');
        expect(panel).not.toBeNull();
    });

    it('exposes sendMessage API method', () => {
        const element = createElement('c-chatbot-container', {
            is: ChatbotContainer
        });
        document.body.appendChild(element);

        expect(typeof element.sendMessage).toBe('function');
    });

    it('exposes focusInput API method', () => {
        const element = createElement('c-chatbot-container', {
            is: ChatbotContainer
        });
        document.body.appendChild(element);

        expect(typeof element.focusInput).toBe('function');
    });
});
