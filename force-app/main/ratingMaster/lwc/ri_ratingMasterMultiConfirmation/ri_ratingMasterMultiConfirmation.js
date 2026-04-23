import { LightningElement, api, track } from 'lwc';
import getMultiPolicyConfirmationData from '@salesforce/apex/RI_RatingMasterController.getMultiPolicyConfirmationData';
import saveEffectiveDates from '@salesforce/apex/RI_RatingMasterController.saveEffectiveDates';
import prepareFloodBundlesForPolicies from '@salesforce/apex/RI_RatingMasterController.prepareFloodBundlesForPolicies';

const LOB_ICONS = {
    HOME: 'utility:home',
    FLOOD: 'utility:water',
    AUTO: 'utility:vehicle',
    CGL: 'utility:case',
    WORK: 'utility:people'
};

export default class Ri_ratingMasterMultiConfirmation extends LightningElement {
    @api policyIds = [];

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
            const data = await getMultiPolicyConfirmationData({ policyIds: this.policyIds });
            this.policies = (data || []).map((p, i) => {
                const addresses = (p.addresses || []).map(a => ({
                    ...a,
                    displayLine: this._buildAddressLine(a)
                }));
                const defaultAddress = addresses[0]?.type || null;
                return {
                    ...p,
                    addresses,
                    selectedAddressType: defaultAddress,
                    effectiveDate: p.effectiveDate || this.todaysDate,
                    showLobWarning: false,
                    iconName: LOB_ICONS[p.lobCode] || 'utility:shield',
                    isExpanded: i === 0,
                    isComplete: false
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
        const parts = [a.street, a.city, a.state, a.postalCode].filter(Boolean);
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
            return {
                ...p,
                addresses,
                hasAddresses: addresses.length > 0,
                panelClass: 'policy-panel' + (p.isExpanded ? ' expanded' : ''),
                chevronClass: 'chevron' + (p.isExpanded ? ' expanded' : ''),
                showWarning: p.showLobWarning && !!p.lobWarning,
                showDuplicateWarning: !!p.isDuplicateAddress
            };
        });
    }

    get canConfirm() {
        return this.policies.length > 0 &&
            this.policies.every(p => this._isPolicyComplete(p) && !p.isDuplicateAddress);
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

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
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
            return;
        }
        if (!this.canConfirm) {
            this.error = 'Please complete effective date and address selection for every policy.';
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
                        country: chosen.country || ''
                    };
                }
            }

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
