import { LightningElement, api } from 'lwc';

export default class Ri_PolicyPipelineActionCell extends LightningElement {
    @api rowId;
    @api policyType;
    @api department;
    @api actionButton;
    
    get buttonLabel() {
        return this.actionButton?.label || 'Action';
    }

    get eventName() {
        return this.actionButton?.eventName || 'buttonclick';
    }

    handleActionButtonClick() {
            const event = new CustomEvent(this.eventName, {
                detail: { 
                    rowId: this.rowId,
                    eventName: this.eventName,
                    ...(this.eventName === 'documentrequest' && {
                        policyType: this.policyType,
                        department: this.department
                    }),
                },
                bubbles: true,      // allow the event to bubble up
                composed: true  
            });
            this.dispatchEvent(event);
    }
}
