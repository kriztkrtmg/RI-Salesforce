import { LightningElement, api } from 'lwc';

export default class RiCustomToggle extends LightningElement {
    @api checked = false;
    @api disabled = false;

    handleToggleClick() {
        if (this.disabled) return;
        
        this.checked = !this.checked;
        
        // Dispatch custom event with the new checked state
        this.dispatchEvent(new CustomEvent('change', {
            detail: { checked: this.checked }
        }));
    }

    get toggleClass() {
        return `custom-toggle ${this.checked ? 'checked' : ''} ${this.disabled ? 'disabled' : ''}`;
    }
}

