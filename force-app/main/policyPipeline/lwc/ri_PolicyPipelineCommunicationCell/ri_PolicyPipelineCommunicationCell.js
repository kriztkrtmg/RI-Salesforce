import { LightningElement, api } from 'lwc';

export default class Ri_PolicyPipelineCommunicationCell extends LightningElement {
    @api rowId;
    
    connectedCallback() {
    }

    handleCommunicationClick() {
        const event = new CustomEvent('actionevent', {
            detail: { 
                rowId: this.rowId,
                eventName: 'communication'
            },
            bubbles: true,
            composed: true  
        });
        
        this.dispatchEvent(event);
    }
}
