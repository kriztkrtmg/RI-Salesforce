/**
 * @description       : Carrier Availability action cell for cancellation pipeline
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 07-29-2025
 * @last modified by  : Sumee
**/
import { LightningElement, api } from 'lwc';

export default class ri_CancellationPipelineActionCell extends LightningElement {
    @api rowId;
    @api actionButtons;
    
    // Constants for default values
    static DEFAULT_LABEL = 'Explore Markets';
    static DEFAULT_EVENT_NAME = 'exploremarket';
        
    get actionButtonLabel() {
        return this.actionButtons && this.actionButtons.length > 0 ? this.actionButtons[0].label : ri_CancellationPipelineActionCell.DEFAULT_LABEL;
    }

    get actionButtonEventName() {
        return this.actionButtons && this.actionButtons.length > 0 ? this.actionButtons[0].eventName : ri_CancellationPipelineActionCell.DEFAULT_EVENT_NAME;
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
        const eventName = this.actionButtonEventName;
        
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
        } else {
            // Error handling for when selected action is not found
            console.error(`Action not found for label: ${selectedLabel}. Available actions:`, this.dropDownActions);
            
            // Dispatch a fallback event with error information
            const errorEvent = new CustomEvent('actionevent', {
                detail: { 
                    rowId: this.rowId,
                    eventName: 'error',
                    error: `Action not found for label: ${selectedLabel}`,
                    selectedLabel: selectedLabel
                },
                bubbles: true,
                composed: true  
            });
            this.dispatchEvent(errorEvent);
        }
    }
} 