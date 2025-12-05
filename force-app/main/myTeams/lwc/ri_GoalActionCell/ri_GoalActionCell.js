import { LightningElement, api } from 'lwc';

export default class Ri_GoalActionCell extends LightningElement {
    @api agencyMemberId;
    @api hasGoal;
    @api actionButtons;

    get ActionButtonLabel() {
        return this.actionButtons[0].label || 'Action';
    }

    get ActionButtonEventName() {
        return this.actionButtons[0].eventName || 'buttonclick';
    }

    get hasDropDownActions() {
        return this.actionButtons && this.actionButtons.length > 1;
    }

    get dropDownActions() {
        return this.actionButtons ? this.actionButtons.slice(1) : [];
    }

    handleMainButtonClick() {
        const eventName = this.ActionButtonEventName;
        
        const event = new CustomEvent('actionevent', {
            detail: { 
                agencyMemberId: this.agencyMemberId,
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
                    agencyMemberId: this.agencyMemberId,
                    eventName: selectedAction.eventName,
                },
                bubbles: true,
                composed: true  
            });
            this.dispatchEvent(customEvent);
        }
    }
}