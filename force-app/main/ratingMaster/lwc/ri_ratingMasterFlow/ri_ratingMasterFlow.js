import { LightningElement, api, track } from 'lwc';
import hasAnyRaterCarrierForPolicies from '@salesforce/apex/RI_RatingMasterController.hasAnyRaterCarrierForPolicies';

const PHASE_LOADING = 'loading';
const PHASE_CONFIRM = 'confirm';
const PHASE_LANDING = 'landing';

export default class Ri_ratingMasterFlow extends LightningElement {
    _policyIds = [];

    @api
    get policyIds() {
        return this._policyIds;
    }
    set policyIds(value) {
        this._policyIds = value || [];
        // Callers may bind is-open before policy-ids (template attribute order), so the
        // isOpen setter can run _decidePhase with an empty list — which makes the rater
        // check return false and wrongly skips the address-confirmation modal. If we're
        // open and still on the loading phase, re-decide now that the ids have arrived.
        if (this._isOpen && this._phase === PHASE_LOADING) {
            this._decidePhase();
        }
    }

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
            this._phase = PHASE_LOADING;
            this._selectedAddresses = {};
            this._floodBundles = [];
            // Only decide once policy ids are present; otherwise stay on the loading phase
            // and let the policyIds setter trigger the decision (handles the case where
            // is-open is bound before policy-ids).
            if (this._policyIds && this._policyIds.length > 0) {
                this._decidePhase();
            }
        }
        this._isOpen = next;
    }

    get isLoadingPhase() {
        return this._phase === PHASE_LOADING;
    }

    get isConfirmPhase() {
        return this._phase === PHASE_CONFIRM;
    }

    get isLandingPhase() {
        return this._phase === PHASE_LANDING;
    }

    async _decidePhase() {
        // No rater carriers anywhere across the selected policies → skip the address-
        // verification modal and drop the user straight on the carriers view where the
        // explore market list is rendered. The modal serves no purpose when nothing is
        // quotable.
        try {
            const hasRater = await hasAnyRaterCarrierForPolicies({ policyIds: this.policyIds || [] });
            this._phase = hasRater ? PHASE_CONFIRM : PHASE_LANDING;
        } catch (e) {
            // Defensive: on any error, fall back to the existing confirm-phase behavior
            // so the user never loses the address verification step they actually need.
            console.warn('[RatingMasterFlow] rater availability check failed; defaulting to confirm phase', e);
            this._phase = PHASE_CONFIRM;
        }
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
