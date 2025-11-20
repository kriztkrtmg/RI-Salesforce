import { LightningElement, api } from 'lwc';

export default class RiAutomationSubscribersModal extends LightningElement {
    @api showModal = false;
    @api automationName = '';
    @api subscribers = [];
    @api isLoading = false;

    get hasSubscribers() {
        return this.subscribersWithKeys.length > 0;
    }

    handleCloseModal() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    // Provide unique keys for template iteration when necessary
    get subscribersWithKeys() {
        if (!Array.isArray(this.subscribers)) {
            return [];
        }

        return this.subscribers.map((subscriber, index) => ({
            ...subscriber,
            key: subscriber.userId || index
        }));
    }
}
