import { LightningElement, api } from 'lwc';

export default class RiCustomToggle extends LightningElement {
    @api checked = false;
    @api disabled = false;
    @api tooltip = '';

    handleToggleClick(event) {
        event.preventDefault();
        if (this.disabled) {
            return;
        }

        const newState = !this.checked;
        this.dispatchEvent(new CustomEvent('change', {
            detail: { checked: newState },
            bubbles: true,
            composed: true
        }));
    }

    get toggleClass() {
        return `custom-toggle ${this.checked ? 'checked' : ''} ${this.disabled ? 'disabled' : ''}`;
    }
}

