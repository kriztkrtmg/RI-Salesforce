/**
 * @description       : Carrier Availability action cell for cancellation pipeline
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 07-29-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api } from 'lwc';

export default class CancellationPipelineActionCell extends LightningElement {
    @api rowId;
    @api actionButtons;
        
    get ActionButtonLabel() {
        return this.actionButtons && this.actionButtons.length > 0 ? this.actionButtons[0].label : 'Explore Markets';
    }

    get ActionButtonEventName() {
        return this.actionButtons && this.actionButtons.length > 0 ? this.actionButtons[0].eventName : 'exploremarket';
    }

    get hasDropDownActions() {
        return this.actionButtons && this.actionButtons.length > 1;
    }

    get dropDownActions() {
        return this.actionButtons ? this.actionButtons.slice(1) : [];
    }

    get hasActions() {
        return this.actionButtons && this.actionButtons.length > 0;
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

    handleMenuSelect(event) {
        const selectedLabel = event.detail.value;
        const selectedAction = this.dropDownActions.find(action => action.label === selectedLabel);
        
        if (selectedAction) {            
            const customEvent = new CustomEvent('actionevent', {
                detail: { 
                    rowId: this.rowId,
                    eventName: selectedAction.eventName,
                },
                bubbles: true,
                composed: true  
            });
            this.dispatchEvent(customEvent);
        }
    }
} 