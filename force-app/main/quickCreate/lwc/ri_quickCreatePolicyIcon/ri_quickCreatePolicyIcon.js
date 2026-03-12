import { LightningElement, api } from 'lwc';

export default class Ri_quickCreatePolicyIcon extends LightningElement {
    @api policyType = '';

    get isHomeowners() {
        return (this.policyType || '').toLowerCase().includes('homeowner');
    }

    get isAuto() {
        return (this.policyType || '').toLowerCase().includes('auto');
    }
}
