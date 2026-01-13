/**
 * @description Policy Drawer component for displaying policy details
 * @author Renegade
 * @group Renewal Pipeline
 */
import { LightningElement, api, track } from 'lwc';

export default class Ri_supersededPolicyDrawer extends LightningElement {
    @api 
    get policyId() {
        return this._policyId;
    }
    set policyId(value) {
        this._policyId = value;
        this.isOpen = !!value;
    }
    _policyId;

    @track isOpen = false;

    handleClose() {
        this.isOpen = false;
        this._policyId = null;
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('drawer-backdrop')) {
            this.handleClose();
        }
    }
}
