import { LightningElement, api } from 'lwc';

export default class Ri_PolicyPipelineActionCell extends LightningElement {
    @api rowId;
    @api actionButton;
    
    get buttonLabel() {
        return this.actionButton?.label || 'Action';
    }

    get eventName() {
        return this.actionButton?.eventName || 'buttonclick';
    }

    handleActionButtonClick() {
        console.log('Button Clicked event for rowId:', this.rowId, ' & eventName:', this.eventName);
            const event = new CustomEvent(this.eventName, {
                detail: { 
                    rowId: this.rowId,
                    eventName: this.eventName
                },
                bubbles: true,      // allow the event to bubble up
                composed: true  
            });
            this.dispatchEvent(event);
    }
}
