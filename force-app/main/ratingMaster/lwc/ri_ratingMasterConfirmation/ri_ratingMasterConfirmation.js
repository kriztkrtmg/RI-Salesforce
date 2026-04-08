import { LightningElement, api, track } from 'lwc';
import getPolicyConfirmationData from '@salesforce/apex/RI_RatingMasterController.getPolicyConfirmationData';
import saveEffectiveDate from '@salesforce/apex/RI_RatingMasterController.saveEffectiveDate';
import startQuoting from '@salesforce/apex/RI_RatingMasterController.startQuoting';
import updateQuoteRequestCarriers from '@salesforce/apex/RI_RatingMasterController.updateQuoteRequestCarriers';

export default class Ri_ratingMasterConfirmation extends LightningElement {
    @api policyId;
    @api carrierCodes = [];
    @api isFullQuote = false;
    @api existingQuoteRequestId;  // If set, skip QR creation
    @api existingHeaders = [];    // Headers from existing session

    @track effectiveDate;
    @track street;
    @track city;
    @track state;
    @track postalCode;
    @track county;
    @track lobWarning;
    @track showLobWarning = false;
    @track isLoading = false;
    @track error;
    @track todaysDate;

    connectedCallback() {
        const dt = new Date();
        this.todaysDate = `${dt.getFullYear()}-${String(dt.getMonth() + 1).padStart(2, '0')}-${String(dt.getDate()).padStart(2, '0')}`;
        this.loadConfirmationData();
    }

    async loadConfirmationData() {
        this.isLoading = true;
        try {
            const data = await getPolicyConfirmationData({ policyId: this.policyId });
            this.effectiveDate = data.effectiveDate || this.todaysDate;
            this.street = data.street || '';
            this.city = data.city || '';
            this.state = data.state || '';
            this.postalCode = data.postalCode || '';
            this.county = data.county || '';
            this.lobWarning = data.lobWarning || '';
            console.log('[Confirmation] Loaded policy data:', data);
        } catch (e) {
            console.error('[Confirmation] Failed to load:', e);
            this.error = e.body?.message || e.message;
        } finally {
            this.isLoading = false;
        }
    }

    get hasAddress() {
        return this.street || this.city || this.state;
    }

    get addressDisplay() {
        const parts = [this.street, this.city, this.state, this.postalCode].filter(Boolean);
        return parts.join(', ');
    }

    get hasError() {
        return !!this.error;
    }

    // ── Handlers ──

    handleDateChange(event) {
        event.stopPropagation();
        const dateInput = event.target;
        const valid = dateInput.checkValidity();
        dateInput.reportValidity();
        if (valid) {
            this.effectiveDate = event.target.value;
            this._checkDateWarning();
        }
    }

    _checkDateWarning() {
        if (!this.effectiveDate || !this.lobWarning) {
            this.showLobWarning = false;
            return;
        }
        const selected = new Date(this.effectiveDate);
        const today = new Date();
        // HOME = 6 months, AUTO = 1 month
        const maxMonths = this.lobWarning.includes('HOME') ? 6 : 1;
        const threshold = new Date(today.getFullYear(), today.getMonth() + maxMonths, today.getDate());
        this.showLobWarning = selected > threshold;
    }

    handleStreetChange(event) {
        this.street = event.target.value;
    }

    handleCityChange(event) {
        this.city = event.target.value;
    }

    handleStateChange(event) {
        this.state = event.target.value;
    }

    handlePostalCodeChange(event) {
        this.postalCode = event.target.value;
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    async handleConfirm() {
        // Validate date input using native browser validation (min date = today)
        const dateInput = this.template.querySelector('[data-id="dateInput"]');
        if (dateInput) {
            const valid = dateInput.checkValidity();
            dateInput.reportValidity();
            if (!valid) {
                return;
            }
        }

        this.isLoading = true;
        this.error = null;

        try {
            // Step 1: Save effective date to policy
            console.log('[Confirmation] Saving effective date:', this.effectiveDate);
            await saveEffectiveDate({
                policyId: this.policyId,
                effectiveDate: this.effectiveDate
            });

            // Step 2: Create Quote_Request__c + get headers
            let quoteRequestId = this.existingQuoteRequestId;
            let headers = this.existingHeaders;

            if (!quoteRequestId) {
                // No existing session — create new Quote_Request__c
                const addressPayload = {
                    street: this.street || '',
                    city: this.city || '',
                    state: this.state || '',
                    postalCode: this.postalCode || '',
                    county: this.county || ''
                };
                console.log('[Confirmation] Creating new Quote Request with carriers:', this.carrierCodes);
                const result = await startQuoting({
                    policyId: this.policyId,
                    carrierCodes: this.carrierCodes,
                    isFullQuote: this.isFullQuote,
                    addressData: addressPayload
                });
                quoteRequestId = result.quoteRequestId;
                headers = result.headers;
                console.log('[Confirmation] Quote Request created:', quoteRequestId);
            } else {
                // Existing session — update carriers and full quote flag in case user changed selection
                console.log('[Confirmation] Updating existing Quote Request:', quoteRequestId);
                headers = await updateQuoteRequestCarriers({
                    quoteRequestId: quoteRequestId,
                    carrierCodes: this.carrierCodes,
                    isFullQuote: this.isFullQuote
                });
            }

            // Dispatch completion
            this.dispatchEvent(new CustomEvent('confirm', {
                detail: {
                    quoteRequestId: quoteRequestId,
                    headers: headers,
                    effectiveDate: this.effectiveDate
                }
            }));
        } catch (e) {
            console.error('[Confirmation] Failed:', e);
            this.error = e.body?.message || e.message;
        } finally {
            this.isLoading = false;
        }
    }
}