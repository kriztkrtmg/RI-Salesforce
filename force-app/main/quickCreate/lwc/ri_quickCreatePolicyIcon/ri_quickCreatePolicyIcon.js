import { LightningElement, api } from 'lwc';

export default class Ri_quickCreatePolicyIcon extends LightningElement {
    @api policyType = '';

    get isHomeowners() {
        return this.policyType === 'Homeowners';
    }

    get isAuto() {
        return this.policyType === 'Personal Auto';
    }
}
