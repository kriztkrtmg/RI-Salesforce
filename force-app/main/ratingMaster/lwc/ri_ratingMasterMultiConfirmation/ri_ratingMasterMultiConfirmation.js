import { LightningElement, api, track } from 'lwc';
import getMultiPolicyConfirmationData from '@salesforce/apex/RI_RatingMasterController.getMultiPolicyConfirmationData';
import saveEffectiveDates from '@salesforce/apex/RI_RatingMasterController.saveEffectiveDates';
import saveRiskAddresses from '@salesforce/apex/RI_RatingMasterController.saveRiskAddresses';
import prepareFloodBundlesForPolicies from '@salesforce/apex/RI_RatingMasterController.prepareFloodBundlesForPolicies';
import triggerAddressBasedPrefill from '@salesforce/apex/RI_RatingMasterController.triggerAddressBasedPrefill';
import getCountyForAddress from '@salesforce/apex/RI_AddressCountyGenerator.getCountyForAddress';

// ri_iconLibrary names. Unknown LOBs fall back to the neutral document glyph.
// Add new ri_iconLibrary branches when FLOOD/CGL/WORK get bespoke artwork.
const LOB_ICONS = {
    HOME: 'home',
    AUTO: 'auto',
    FLOOD: 'flood',
    CGL: 'document',
    WORK: 'document'
};

export default class Ri_ratingMasterMultiConfirmation extends LightningElement {
    @api policyIds = [];
    // Caller-supplied entry point. When 'policyHeader', the standalone Flood path is
    // enabled — Flood policies are surfaced in the multi-confirm accordion instead of
    // being filtered server-side. Undefined for QuickCreate (existing behavior).
    @api source;

    @track policies = [];
    @track isLoading = false;
    @track error;
    @track todaysDate;
    @track expandedPolicyId;

    connectedCallback() {
        const dt = new Date();
        this.todaysDate = `${dt.getFullYear()}-${String(dt.getMonth() + 1).padStart(2, '0')}-${String(dt.getDate()).padStart(2, '0')}`;
        this.loadData();
    }

    async loadData() {
        this.isLoading = true;
        this.error = null;
        try {
            const data = await getMultiPolicyConfirmationData({
                policyIds: this.policyIds,
                allowFlood: this.source === 'policyHeader'
            });
            this.policies = (data || []).map((p) => {
                const addresses = (p.addresses || []).map(a => {
                    const withCounty = { ...a, county: a.county || '' };
                    withCounty.displayLine = this._buildAddressLine(withCounty);
                    return withCounty;
                });
                const defaultAddress = addresses[0]?.type || null;
                return {
                    ...p,
                    addresses,
                    selectedAddressType: defaultAddress,
                    effectiveDate:
                        p.effectiveDate && p.effectiveDate >= this.todaysDate
                            ? p.effectiveDate
                            : this.todaysDate,
                    showLobWarning: false,
                    iconName: LOB_ICONS[p.lobCode] || 'document',
                    isExpanded: true,
                    isComplete: false,
                    isEditingAddress: false,
                    isVerifyingCounty: false,
                    countyError: null,
                    editForm: { street: '', city: '', state: '', postalCode: '', country: '', county: '' }
                };
            });
            this.expandedPolicyId = this.policies[0]?.policyId || null;
            this._recomputeCompletion();
            this._recomputeDuplicates();
        } catch (e) {
            console.error('[MultiConfirm] Failed to load:', e);
            this.error = e.body?.message || e.message;
        } finally {
            this.isLoading = false;
        }
    }

    _buildAddressLine(a) {
        const parts = [a.street, a.city, a.state, a.postalCode, a.county].filter(Boolean);
        return parts.join(', ');
    }

    _recomputeCompletion() {
        this.policies = this.policies.map(p => ({
            ...p,
            isComplete: this._isPolicyComplete(p)
        }));
    }

    _isPolicyComplete(p) {
        if (!p.effectiveDate) return false;
        if (p.addresses.length > 0 && !p.selectedAddressType) return false;
        return true;
    }

    _addressKey(addr) {
        if (!addr) return '';
        return [addr.street, addr.city, addr.state, addr.postalCode]
            .map(s => (s || '').trim().toLowerCase())
            .join('|');
    }

    // Bucket selected (lob, address) combos across policies. Any bucket with >1
    // policy is a duplicate — flag every member so the modal shows a warning and
    // the Confirm button is blocked. LOBs are isolated: a Home and an Auto at
    // the same address do NOT collide.
    _recomputeDuplicates() {
        const buckets = {};
        for (const p of this.policies) {
            const chosen = p.addresses.find(a => a.type === p.selectedAddressType);
            if (!chosen) continue;
            const key = `${p.lobCode || ''}|${this._addressKey(chosen)}`;
            if (!buckets[key]) buckets[key] = [];
            buckets[key].push(p.policyId);
        }
        const dupIds = new Set();
        for (const ids of Object.values(buckets)) {
            if (ids.length > 1) ids.forEach(id => dupIds.add(id));
        }
        this.policies = this.policies.map(p => {
            const isDup = dupIds.has(p.policyId);
            return {
                ...p,
                isDuplicateAddress: isDup,
                duplicateWarning: isDup
                    ? `Another ${p.policyType || 'policy'} has the same address. Change the address or remove one of them.`
                    : null
            };
        });
    }

    // ── Computed ──

    get displayPolicies() {
        return this.policies.map(p => {
            const addresses = p.addresses.map(a => ({
                ...a,
                isSelected: a.type === p.selectedAddressType,
                radioId: `addr-${p.policyId}-${a.type}`,
                cardClass: 'address-card' + (a.type === p.selectedAddressType ? ' address-card-selected' : '')
            }));
            const hasCounty = !!(p.editForm && p.editForm.county && p.editForm.county.trim());
            const hasFullAddress = !!(p.editForm &&
                p.editForm.street && p.editForm.city && p.editForm.state && p.editForm.postalCode);
            return {
                ...p,
                addresses,
                hasAddresses: addresses.length > 0,
                panelClass: 'policy-panel' + (p.isExpanded ? ' expanded' : ''),
                chevronClass: 'chevron' + (p.isExpanded ? ' expanded' : ''),
                showWarning: p.showLobWarning && !!p.lobWarning,
                showDuplicateWarning: !!p.isDuplicateAddress,
                isGenerateDisabled: p.isVerifyingCounty || !hasFullAddress,
                isSaveDisabled: p.isVerifyingCounty || !hasCounty
            };
        });
    }

    get canConfirm() {
        return this.policies.length > 0 &&
            this.policies.every(p =>
                this._isPolicyComplete(p) && !p.isDuplicateAddress && !p.isEditingAddress
            );
    }

    get isConfirmDisabled() {
        return this.isLoading || !this.canConfirm;
    }

    get hasError() {
        return !!this.error;
    }

    // ── Handlers ──

    handleTogglePanel(event) {
        const policyId = event.currentTarget.dataset.id;
        this.policies = this.policies.map(p => ({
            ...p,
            isExpanded: p.policyId === policyId ? !p.isExpanded : p.isExpanded
        }));
    }

    handleDateChange(event) {
        const policyId = event.currentTarget.dataset.id;
        const input = event.target;
        const valid = input.checkValidity();
        input.reportValidity();
        if (!valid) return;
        const value = input.value;
        this.policies = this.policies.map(p => {
            if (p.policyId !== policyId) return p;
            const showWarn = this._shouldShowWarning(value, p.lobCode);
            return { ...p, effectiveDate: value, showLobWarning: showWarn };
        });
        this._recomputeCompletion();
        this._recomputeDuplicates();
    }

    // Native <input type="date"> only opens the picker on the trailing icon.
    // Triggering showPicker() on click makes the whole field clickable — matches
    // the dynamic-question UX in ri_ratingMasterQuestionStep / FormQuestion.
    handleDateInputClick(event) {
        const input = event.currentTarget;
        if (typeof input?.showPicker !== 'function') return;
        try {
            input.showPicker();
        } catch (e) {
            // Silent — native icon-click still works as fallback.
        }
    }

    _shouldShowWarning(dateStr, lobCode) {
        if (!dateStr) return false;
        const selected = new Date(dateStr);
        const today = new Date();
        const maxMonths = lobCode === 'AUTO' ? 1 : 6;
        const threshold = new Date(today.getFullYear(), today.getMonth() + maxMonths, today.getDate());
        return selected > threshold;
    }

    handleAddressSelect(event) {
        const policyId = event.currentTarget.dataset.id;
        const addressType = event.currentTarget.dataset.type;
        this.policies = this.policies.map(p =>
            p.policyId === policyId ? { ...p, selectedAddressType: addressType } : p
        );
        this._recomputeCompletion();
        this._recomputeDuplicates();
    }

    // ── Address edit mode ──

    handleStartEditAddress(event) {
        // The edit button sits inside the address card <label>, which has its own
        // click handler. Stop propagation so clicking the pencil doesn't re-select
        // the radio.
        event.preventDefault();
        event.stopPropagation();
        const policyId = event.currentTarget.dataset.id;
        this.policies = this.policies.map(p => {
            if (p.policyId !== policyId) return p;
            const chosen = p.addresses.find(a => a.type === p.selectedAddressType);
            return {
                ...p,
                isEditingAddress: true,
                countyError: null,
                editForm: {
                    street: chosen?.street || '',
                    city: chosen?.city || '',
                    state: chosen?.state || '',
                    postalCode: chosen?.postalCode || '',
                    country: chosen?.country || '',
                    county: chosen?.county || ''
                }
            };
        });
    }

    handleCancelEditAddress(event) {
        const policyId = event.currentTarget.dataset.id;
        this.policies = this.policies.map(p =>
            p.policyId === policyId ? { ...p, isEditingAddress: false } : p
        );
    }

    handleEditAddressChange(event) {
        const policyId = event.currentTarget.dataset.id;
        const detail = event.detail || {};
        // Address changed → clear county; user can type one or let Save auto-fill it.
        this.policies = this.policies.map(p => {
            if (p.policyId !== policyId) return p;
            return {
                ...p,
                editForm: {
                    street: detail.street || '',
                    city: detail.city || '',
                    state: detail.province || '',
                    postalCode: detail.postalCode || '',
                    country: detail.country || '',
                    county: ''
                }
            };
        });
    }

    handleCountyInputChange(event) {
        const policyId = event.currentTarget.dataset.id;
        const value = event.detail?.value ?? event.target?.value ?? '';
        this.policies = this.policies.map(p =>
            p.policyId === policyId
                ? {
                    ...p,
                    editForm: { ...p.editForm, county: value },
                    // Clear the inline error as soon as the user starts typing a county.
                    countyError: value && value.trim() ? null : p.countyError
                  }
                : p
        );
    }

    handleSaveEditAddress(event) {
        const policyId = event.currentTarget.dataset.id;
        // Validate the lightning-input-address inline before applying.
        const addrInput = this.template.querySelector(
            `lightning-input-address[data-id="${policyId}"]`
        );
        if (addrInput) {
            const valid = addrInput.checkValidity();
            addrInput.reportValidity();
            if (!valid) return;
        }

        const policy = this.policies.find(p => p.policyId === policyId);
        if (!policy) return;
        const f = policy.editForm;

        // County is mandatory and must be filled before Save fires. The button
        // is disabled by the template when blank — this is a defensive guard.
        const county = (f.county || '').trim();
        if (!county) {
            this.policies = this.policies.map(p =>
                p.policyId === policyId
                    ? { ...p, countyError: 'Enter a county or click Generate County.' }
                    : p
            );
            return;
        }

        this.policies = this.policies.map(p => {
            if (p.policyId !== policyId) return p;
            const updatedAddresses = p.addresses.map(a => {
                if (a.type !== p.selectedAddressType) return a;
                const next = {
                    ...a,
                    street: f.street,
                    city: f.city,
                    state: f.state,
                    postalCode: f.postalCode,
                    country: f.country,
                    county
                };
                next.displayLine = this._buildAddressLine(next);
                return next;
            });
            return {
                ...p,
                addresses: updatedAddresses,
                isEditingAddress: false,
                isVerifyingCounty: false,
                countyError: null,
                editForm: { ...f, county }
            };
        });
        this._recomputeCompletion();
        this._recomputeDuplicates();
    }

    // Explicit Generate County trigger. Rules:
    //   1. Skip the Google call when any of street/city/state/postal is blank.
    //   2. Skip the Google call when the four address fields match the policy's
    //      currently-stored chosen address — reuse that address's county
    //      (which was hydrated from Policy.Risk_Address_County__c on load).
    // Otherwise, hit the generator and bubble up any failure as an inline error.
    async handleGenerateCounty(event) {
        const policyId = event.currentTarget.dataset.id;
        const policy = this.policies.find(p => p.policyId === policyId);
        if (!policy) return;
        const f = policy.editForm;

        if (!f.street || !f.city || !f.state || !f.postalCode) {
            this.policies = this.policies.map(p =>
                p.policyId === policyId
                    ? { ...p, countyError: 'Enter street, city, state, and ZIP before generating.' }
                    : p
            );
            return;
        }

        // Rule 2 cache: if the user reverted to the address that's already on
        // the chosen card, take that card's county verbatim. Avoids a redundant
        // Google call on a no-op re-edit.
        const chosen = policy.addresses.find(a => a.type === policy.selectedAddressType);
        if (chosen && this._addressMatches(f, chosen) && chosen.county) {
            this._applyGeneratedCounty(policyId, chosen.county);
            return;
        }

        this.policies = this.policies.map(p =>
            p.policyId === policyId
                ? { ...p, isVerifyingCounty: true, countyError: null }
                : p
        );
        const county = await this._lookupCounty(f.street, f.city, f.state, f.postalCode);
        if (!county) {
            this.policies = this.policies.map(p =>
                p.policyId === policyId
                    ? {
                        ...p,
                        isVerifyingCounty: false,
                        countyError: 'County could not be determined from this address. Please enter it manually.'
                      }
                    : p
            );
            return;
        }
        this._applyGeneratedCounty(policyId, county);
    }

    _applyGeneratedCounty(policyId, county) {
        this.policies = this.policies.map(p =>
            p.policyId === policyId
                ? {
                    ...p,
                    isVerifyingCounty: false,
                    countyError: null,
                    editForm: { ...p.editForm, county }
                  }
                : p
        );
        // lightning-input latches its native "Complete this field" required-
        // validation state from the previous empty value and doesn't re-render
        // it just because we changed `value`. Force a re-evaluation on the next
        // tick (after the new value reaches the DOM) so the inline error clears.
        Promise.resolve().then(() => {
            const input = this.template.querySelector(
                `lightning-input.county-input[data-id="${policyId}"]`
            );
            if (input && typeof input.reportValidity === 'function') {
                input.reportValidity();
            }
        });
    }

    _addressMatches(f, a) {
        const norm = v => (v || '').trim().toLowerCase();
        return norm(f.street) === norm(a.street) &&
            norm(f.city) === norm(a.city) &&
            norm(f.state) === norm(a.state) &&
            norm(f.postalCode) === norm(a.postalCode);
    }

    // Wraps RI_AddressCountyGenerator.getCountyForAddress. Returns '' on missing
    // inputs, blank API response, or any error — caller decides how to surface.
    async _lookupCounty(street, city, stateCode, postalCode) {
        if (!street || !city || !stateCode || !postalCode) return '';
        try {
            const result = await getCountyForAddress({ street, city, stateCode, postalCode });
            return result || '';
        } catch (e) {
            console.warn('[MultiConfirm] County lookup failed:', e);
            return '';
        }
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    // Surface the top-of-page error banner when the user has scrolled past it.
    // Without this the user can click Confirm at the bottom of a long list,
    // see no visible feedback, and assume the click was lost.
    _scrollErrorIntoView() {
        Promise.resolve().then(() => {
            const banner = this.template.querySelector('.mc-error');
            if (banner && typeof banner.scrollIntoView === 'function') {
                banner.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        });
    }

    async handleConfirm() {
        // Validate date inputs natively
        const dateInputs = this.template.querySelectorAll('[data-role="dateInput"]');
        for (const input of dateInputs) {
            const valid = input.checkValidity();
            input.reportValidity();
            if (!valid) return;
        }
        if (this.policies.some(p => p.isDuplicateAddress)) {
            this.error = 'Two or more policies of the same type share an address. Change the address or remove one before continuing.';
            this._scrollErrorIntoView();
            return;
        }
        if (!this.canConfirm) {
            this.error = 'Please complete effective date and address selection for every policy.';
            this._scrollErrorIntoView();
            return;
        }

        // County is required on every chosen address. Validate BEFORE any
        // server call so we don't half-persist effective dates only to bail.
        // The user owns county entry via the Risk Address editor's Generate
        // County / manual input — we never auto-fill silently here.
        const missingCountyPolicies = this.policies
            .map(p => ({ p, chosen: p.addresses.find(a => a.type === p.selectedAddressType) }))
            .filter(({ chosen }) => chosen && !chosen.county)
            .map(({ p }) => p.policyType || p.policyName || p.policyId);
        if (missingCountyPolicies.length > 0) {
            this.error = `County is missing for: ${missingCountyPolicies.join(', ')}. Open the Risk Address editor and click Generate County (or enter it manually) before continuing.`;
            this._scrollErrorIntoView();
            return;
        }

        this.isLoading = true;
        this.error = null;
        try {
            const effectiveDateByPolicyId = {};
            for (const p of this.policies) {
                if (p.policyId && p.effectiveDate) {
                    effectiveDateByPolicyId[p.policyId] = p.effectiveDate;
                }
            }
            console.log('[MultiConfirm] Saving effective dates:', effectiveDateByPolicyId);
            await saveEffectiveDates({ effectiveDateByPolicyId });

            const policyAddresses = {};
            for (const p of this.policies) {
                const chosen = p.addresses.find(a => a.type === p.selectedAddressType);
                if (chosen) {
                    policyAddresses[p.policyId] = {
                        type: chosen.type,
                        street: chosen.street || '',
                        city: chosen.city || '',
                        state: chosen.state || '',
                        postalCode: chosen.postalCode || '',
                        country: chosen.country || '',
                        county: chosen.county || ''
                    };
                }
            }

            // Persist any Risk Address edits back onto the policies. The server
            // diffs per-policy and is a no-op for unchanged addresses. It also
            // migrates the paired Flood's Risk Address from old → new when a
            // Homeowners policy's address changes, so we don't spawn duplicate
            // Flood records.
            console.log('[MultiConfirm] Saving risk addresses:', policyAddresses);
            await saveRiskAddresses({ addressByPolicyId: policyAddresses });

            // Prepare the Flood bundle for any Homeowners policies while we have the
            // confirmed address — server will find-or-create the Flood policy + Flood QR
            // so the submit hot path can skip that work. Failures here are logged but
            // non-blocking: the submit fallback still handles find-or-create.
            let floodBundles = [];
            try {
                floodBundles = await prepareFloodBundlesForPolicies({ addressByPolicyId: policyAddresses }) || [];
                console.log('[MultiConfirm] Prepared Flood bundles:', floodBundles);
            } catch (floodErr) {
                console.warn('[MultiConfirm] Flood bundle prep failed (non-blocking):', floodErr);
            }

            // Kick off Risk-Address-based prefill for every confirmed policy
            // (Home/Auto from input + paired Flood policies created above).
            // Runs server-side via @Future so the user proceeds immediately
            // into the quoting workspace; assets land on the Account before
            // the SAGE_VEHICLE / SAGE_PROPERTY question header is reached.
            const policyIdsForPrefill = [
                ...this.policyIds,
                ...((floodBundles || [])
                    .map(b => b && b.floodPolicyId)
                    .filter(Boolean))
            ];
            if (policyIdsForPrefill.length > 0) {
                triggerAddressBasedPrefill({ policyIds: policyIdsForPrefill })
                    .catch(prefillErr => {
                        console.warn(
                            '[MultiConfirm] Prefill kickoff failed (non-blocking):',
                            prefillErr
                        );
                    });
            }

            this.dispatchEvent(new CustomEvent('confirm', {
                detail: { policyAddresses, floodBundles }
            }));
        } catch (e) {
            console.error('[MultiConfirm] Save failed:', e);
            this.error = e.body?.message || e.message;
        } finally {
            this.isLoading = false;
        }
    }
}
