import { LightningElement } from 'lwc';

export default class Ri_PolicyPipelineBulkActions extends LightningElement {
    /**
     * @description Handles click on Create Follow Up button
     * Dispatches an event to the parent component to open the follow up modal
     */
    handleCreateFollowUp() {
        // Dispatch a custom event to notify parent component to open the follow up modal
        this.dispatchEvent(new CustomEvent('openfollowupmodal'));
    }

    handleMarkAsLost() {
        // Dispatch a custom event to notify parent component to open the mark as lost modal
        this.dispatchEvent(new CustomEvent('openmarkaslostmodal'));
    }

    handleSendPortalLink() {
        // Dispatch a custom event to notify parent component to send portal links
        this.dispatchEvent(new CustomEvent('sendportallink'));
    }
}