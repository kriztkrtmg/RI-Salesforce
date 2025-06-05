import { LightningElement, api } from 'lwc';

export default class Ri_PolicyPipelineActionCell extends LightningElement {
    @api rowId;
    @api buttonActions;
    @api dropDownActions;

    handleEdit() {
        console.log('handleEdit');
        const evt = new CustomEvent('buttonedit', {
            detail: { rowId: this.rowId, action: 'edit' }
        });
        this.dispatchEvent(evt);
    }

    handleMenuSelect(event) {
        const selectedValue = event.detail.value;
        console.log('selectedValue for rowId', this.rowId, 'is ', selectedValue);
        
        const evt = new CustomEvent('menuselect', {
            detail: { rowId: this.rowId, action: selectedValue }
        });
        this.dispatchEvent(evt);
    }
}
