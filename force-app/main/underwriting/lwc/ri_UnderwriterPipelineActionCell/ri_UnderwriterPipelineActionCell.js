import { LightningElement, api } from 'lwc';

export default class Ri_UnderwriterPipelineActionCell extends LightningElement {
    @api rowId;
    @api actionButtons;
        
    get ActionButtonLabel() {
        return this.actionButtons && this.actionButtons.length > 0 ? this.actionButtons[0].label : 'Action';
    }

    get ActionButtonEventName() {
        return this.actionButtons && this.actionButtons.length > 0 ? this.actionButtons[0].eventName : 'buttonclick';
    }

    handleMainButtonClick() {
        const eventName = this.ActionButtonEventName;
        
        const event = new CustomEvent('actionevent', {
            detail: { 
                rowId: this.rowId,
                eventName: eventName,
            },
            bubbles: true,
            composed: true  
        });
        this.dispatchEvent(event);
    }
}
