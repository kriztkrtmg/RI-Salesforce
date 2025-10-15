import { LightningElement } from 'lwc';

export default class Ri_CancellationPipelineBulkActions extends LightningElement {
    /**
     * @description Handles click on Send Portal Link button
     * Dispatches an event to the parent component to send portal links
     */
    handleSendPortalLink() {
        // Dispatch a custom event to notify parent component to send portal links
        this.dispatchEvent(new CustomEvent('sendportallink'));
    }
}
