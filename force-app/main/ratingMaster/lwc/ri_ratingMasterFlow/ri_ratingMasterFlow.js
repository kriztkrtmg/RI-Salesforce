import { LightningElement, api, track } from 'lwc';

const PHASE_CONFIRM = 'confirm';
const PHASE_LANDING = 'landing';

export default class Ri_ratingMasterFlow extends LightningElement {
    @api policyIds = [];

    _isOpen = false;
    @track _phase = PHASE_CONFIRM;
    @track _selectedAddresses = {};
    @track _floodBundles = [];

    @api
    get isOpen() {
        return this._isOpen;
    }
    set isOpen(value) {
        const next = value === true || value === 'true';
        if (next && !this._isOpen) {
            this._phase = PHASE_CONFIRM;
            this._selectedAddresses = {};
            this._floodBundles = [];
        }
        this._isOpen = next;
    }

    get isConfirmPhase() {
        return this._phase === PHASE_CONFIRM;
    }

    handleConfirm(event) {
        this._selectedAddresses = event.detail?.policyAddresses || {};
        this._floodBundles = event.detail?.floodBundles || [];
        this._phase = PHASE_LANDING;
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleSaveAndExit() {
        this.dispatchEvent(new CustomEvent('complete'));
        this.dispatchEvent(new CustomEvent('close'));
    }
}
