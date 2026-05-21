import { LightningElement, api, track } from 'lwc';

const PHASE_CONFIRM = 'confirm';
const PHASE_LANDING = 'landing';

export default class Ri_ratingMasterFlow extends LightningElement {
    @api policyIds = [];
    // Set by callers to identify their entry point (e.g. 'policyHeader' from the Policy
    // flexipage Start Quoting action). Undefined when opened from QuickCreate.
    @api source;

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

    handleScrollToTop() {
        // Slotted children's parent walk-up can't reach popupModal's .modal-content
        // (it lives in popupModal's shadow). Forward the request to popupModal's API.
        const modal = this.template.querySelector('c-popup-modal');
        if (modal && typeof modal.scrollContentToTop === 'function') {
            modal.scrollContentToTop();
        }
    }
}
