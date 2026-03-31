/**
 * @description Quote Assist Modal - Allows agents to submit Quote Assist or Referral Handoff
 *              requests from the Policy Header. Includes support type selection, expected turnaround,
 *              carrier search with autocomplete, document uploads, and additional notes.
 * @author      Ranjan Koirala
 * @date        2025-11-25
 */
import { LightningElement, api } from 'lwc';

import USER_ID from '@salesforce/user/Id';
import getPolicyInfo from '@salesforce/apex/RI_QuoteAssistController.getPolicyInfo';
import getQuoteAssistQueueId from '@salesforce/apex/RI_QuoteAssistController.getQuoteAssistQueueId';
import getIssuingCarriers from '@salesforce/apex/RI_QuoteAssistController.getIssuingCarriers';
import createQuoteAssist from '@salesforce/apex/RI_QuoteAssistController.createQuoteAssist';

const QUOTE_ASSIST_TYPE = 'Quote Assist';
const REFERRAL_HANDOFF_TYPE = 'Referral Handoff';
const MODAL_CLOSE_DELAY = 2000;
const SUCCESS_MESSAGE_TEMPLATE = '{0} request submitted successfully';
const SUCCESS_WITH_DOCS_MESSAGE_TEMPLATE =
    'Documents uploaded and {0} request submitted successfully';
const DEFAULT_ERROR_MESSAGE = 'An unexpected error occurred';
const MS_PER_DAY = 86400000;

const US_STATE_NAMES = {
    AL: 'Alabama',
    AK: 'Alaska',
    AZ: 'Arizona',
    AR: 'Arkansas',
    CA: 'California',
    CO: 'Colorado',
    CT: 'Connecticut',
    DE: 'Delaware',
    FL: 'Florida',
    GA: 'Georgia',
    HI: 'Hawaii',
    ID: 'Idaho',
    IL: 'Illinois',
    IN: 'Indiana',
    IA: 'Iowa',
    KS: 'Kansas',
    KY: 'Kentucky',
    LA: 'Louisiana',
    ME: 'Maine',
    MD: 'Maryland',
    MA: 'Massachusetts',
    MI: 'Michigan',
    MN: 'Minnesota',
    MS: 'Mississippi',
    MO: 'Missouri',
    MT: 'Montana',
    NE: 'Nebraska',
    NV: 'Nevada',
    NH: 'New Hampshire',
    NJ: 'New Jersey',
    NM: 'New Mexico',
    NY: 'New York',
    NC: 'North Carolina',
    ND: 'North Dakota',
    OH: 'Ohio',
    OK: 'Oklahoma',
    OR: 'Oregon',
    PA: 'Pennsylvania',
    RI: 'Rhode Island',
    SC: 'South Carolina',
    SD: 'South Dakota',
    TN: 'Tennessee',
    TX: 'Texas',
    UT: 'Utah',
    VT: 'Vermont',
    VA: 'Virginia',
    WA: 'Washington',
    WV: 'West Virginia',
    WI: 'Wisconsin',
    WY: 'Wyoming',
    DC: 'District of Columbia',
};

function formatJoinList(items) {
    if (items.length === 0) return '';
    if (items.length === 1) return items[0];
    return `${items.slice(0, -1).join(', ')} and ${items[items.length - 1]}`;
}

function computeBusinessDays(startDate, endDate) {
    if (!startDate || !endDate || endDate <= startDate) return 0;

    const start = new Date(startDate);
    start.setDate(start.getDate() + 1);

    const totalDays = Math.floor((endDate - start) / MS_PER_DAY) + 1;
    if (totalDays <= 0) return 0;

    const fullWeeks = Math.floor(totalDays / 7);
    const remainder = totalDays % 7;
    let bizDays = fullWeeks * 5;
    let dow = start.getDay();

    for (let i = 0; i < remainder; i++) {
        if (dow !== 0 && dow !== 6) bizDays++;
        dow = (dow + 1) % 7;
    }

    return bizDays;
}

export default class Ri_QuoteAssist extends LightningElement {
    @api recordId;
    @api show = false;

    // State
    isLoading = true;
    isSubmitting = false;
    isUploading = false;
    _initialized = false;

    // Form Fields
    supportType = QUOTE_ASSIST_TYPE;
    turnaroundDate = '';
    additionalNotes = '';

    // Carrier Multi-select
    allCarrierOptions = [];
    selectedCarrierPills = [];

    // Internal State
    queueId = '';
    errorMessage = '';
    successMessage = '';
    closeTimeoutId = null;
    isProspectivePolicy = false;
    isEnabledForState = false;
    policyState = '';
    departmentType = '';
    lobType = '';
    isOnQuoteAssist = false;
    existingQuoteAssistType = '';
    existingQuoteAssistOwnerName = '';
    isExistingQuoteAssistClaimed = false;
    availableConfigs = [];

    // ============================================
    // Lifecycle
    // ============================================

    renderedCallback() {
        if (this.show && !this._initialized) {
            this._initialized = true;
            this.initializeComponent();
        }
    }

    disconnectedCallback() {
        this.clearCloseTimeout();
    }

    async initializeComponent() {
        try {
            this.isLoading = true;
            this.clearMessages();

            if (!this.recordId) {
                this.showError('Policy record ID is required.');
                return;
            }

            const [policyInfo, queueIdResult, carriersResult] =
                await Promise.all([
                    getPolicyInfo({ policyId: this.recordId }),
                    getQuoteAssistQueueId(),
                    getIssuingCarriers(),
                ]);

            this.queueId = queueIdResult;
            this.allCarrierOptions = (carriersResult || []).map((c) => ({
                value: c.value,
                label: c.label,
            }));

            this.isProspectivePolicy = policyInfo?.isProspectivePolicy === true;
            this.isEnabledForState = policyInfo?.isEnabledForState === true;
            this.policyState = policyInfo?.policyState || '';
            this.departmentType = policyInfo?.departmentType || '';
            this.lobType = policyInfo?.lobType || '';
            this.isOnQuoteAssist = policyInfo?.isOnQuoteAssist === true;
            this.existingQuoteAssistType =
                policyInfo?.existingQuoteAssistType || '';
            this.existingQuoteAssistOwnerName =
                policyInfo?.existingQuoteAssistOwnerName || '';
            this.isExistingQuoteAssistClaimed =
                policyInfo?.isExistingQuoteAssistClaimed === true;
            this.availableConfigs = policyInfo?.availableConfigs || [];
        } catch (error) {
            this.showError(this.getErrorMessage(error));
        } finally {
            this.isLoading = false;
        }
    }

    // ============================================
    // Modal Close / Backdrop
    // ============================================

    handleBackdropClick() {
        if (!this.isSubmitting) {
            this.dispatchClose();
        }
    }

    handleWrapperClick(event) {
        event.stopPropagation();
    }

    handleCancel() {
        if (!this.isSubmitting) {
            this.dispatchClose();
        }
    }

    handleKeydown(event) {
        if (event.key === 'Escape' && !this.isSubmitting) {
            this.dispatchClose();
        }
    }

    dispatchClose() {
        this.clearCloseTimeout();
        this._initialized = false;
        this.resetFormFields();
        this.dispatchEvent(new CustomEvent('close'));
    }

    clearCloseTimeout() {
        if (this.closeTimeoutId) {
            clearTimeout(this.closeTimeoutId);
            this.closeTimeoutId = null;
        }
    }

    // ============================================
    // Support Type (Radio Cards)
    // ============================================

    handleSupportTypeSelect(event) {
        const value = event.currentTarget.dataset.value;
        if (value) {
            this.supportType = value;
        }
    }

    handleCardKeydown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.handleSupportTypeSelect(event);
        }
    }

    get isQuoteAssistSelected() {
        return this.supportType === QUOTE_ASSIST_TYPE;
    }

    get isReferralHandoffSelected() {
        return this.supportType === REFERRAL_HANDOFF_TYPE;
    }

    get quoteAssistCardClass() {
        return `support-type-card${this.isQuoteAssistSelected ? ' selected' : ''}`;
    }

    get referralHandoffCardClass() {
        return `support-type-card${this.isReferralHandoffSelected ? ' selected' : ''}`;
    }

    get quoteAssistRadioClass() {
        return `radio-outer${this.isQuoteAssistSelected ? ' selected' : ''}`;
    }

    get referralHandoffRadioClass() {
        return `radio-outer${this.isReferralHandoffSelected ? ' selected' : ''}`;
    }

    get documentUploadLabel() {
        const typeLabel = this.supportType || QUOTE_ASSIST_TYPE;
        return `Uploaded on ${typeLabel.toLowerCase()} request`;
    }

    // ============================================
    // Form Field Handlers
    // ============================================

    handleTurnaroundDateChange(event) {
        this.turnaroundDate = event.detail.value || '';
    }

    handleCarrierSelect(event) {
        const { value, label } = event.detail;
        if (
            !value ||
            this.selectedCarrierPills.some((pill) => pill.name === value)
        ) {
            return;
        }

        this.selectedCarrierPills = [
            ...this.selectedCarrierPills,
            { label, name: value },
        ];
    }

    handleRemoveCarrier(event) {
        const carrierValue = event.detail.item.name;
        this.selectedCarrierPills = this.selectedCarrierPills.filter(
            (pill) => pill.name !== carrierValue
        );
    }

    handleAdditionalNotesChange(event) {
        this.additionalNotes = event.detail.value || '';
    }

    // ============================================
    // Getters - Carrier Selection
    // ============================================

    get availableCarrierOptions() {
        const selectedValues = new Set(
            this.selectedCarrierPills.map((p) => p.name)
        );
        return this.allCarrierOptions.filter(
            (opt) => !selectedValues.has(opt.value)
        );
    }

    get hasSelectedCarriers() {
        return this.selectedCarrierPills.length > 0;
    }

    get carriersRequestedString() {
        return this.selectedCarrierPills.map((pill) => pill.label).join('; ');
    }

    // ============================================
    // Getters - Expected Turnaround
    // ============================================

    get minTurnaroundDate() {
        const tomorrow = new Date();
        tomorrow.setDate(tomorrow.getDate() + 1);
        return tomorrow.toISOString().split('T')[0];
    }

    get businessDaysDisplay() {
        if (!this.turnaroundDate) return '';

        const days = computeBusinessDays(
            new Date(),
            new Date(this.turnaroundDate + 'T00:00:00')
        );

        if (days <= 0) return '';
        return `${days} Business Day${days !== 1 ? 's' : ''}`;
    }

    // ============================================
    // Getters - Form State & Banners
    // ============================================

    get isSubmittingDisabled() {
        return this.isSubmitting || !this.supportType || !this.turnaroundDate;
    }

    get submitButtonLabel() {
        return this.isSubmitting ? 'Submitting...' : 'Send Request';
    }

    get showForm() {
        return this.isFeatureEnabled && !this.isOnQuoteAssist;
    }

    get isFeatureEnabled() {
        return this.isProspectivePolicy && this.isEnabledForState;
    }

    get showNotEnabledBanner() {
        return !this.isFeatureEnabled;
    }

    get hasMissingFields() {
        return this.isProspectivePolicy && (!this.policyState || !this.departmentType || !this.lobType);
    }

    get notEnabledMessage() {
        if (!this.isProspectivePolicy) {
            return 'Quote Assist is only available for prospective policies. This policy is not eligible for a Quote Assist request.';
        }

        const missing = [];
        if (!this.policyState) missing.push('a risk address');
        if (!this.departmentType) missing.push('a department');
        if (!this.lobType) missing.push('a line of business');

        if (missing.length > 0) {
            return `Quote Assist cannot determine eligibility. Please ensure the policy has ${formatJoinList(missing)} configured.`;
        }

        const code = this.policyState || '';
        const state =
            US_STATE_NAMES[code.toUpperCase()] || code || 'this state';
        return `Quote Assist is currently unavailable for ${this.lobType || ''} policies under the ${this.departmentType || ''} department in ${state}.`;
    }

    get availabilityRows() {
        if (
            this.hasMissingFields ||
            !this.isProspectivePolicy ||
            !this.availableConfigs?.length
        ) {
            return [];
        }
        return this.availableConfigs.map((config, idx) => {
            const base = `${config.department}-${config.lob}-${idx}`;
            return {
                department: config.department || '',
                lob: config.lob || '',
                states: config.states || '',
                deptKey: `${base}-dept`,
                sep1Key: `${base}-sep1`,
                lobKey: `${base}-lob`,
                sep2Key: `${base}-sep2`,
                statesKey: `${base}-states`,
            };
        });
    }

    get showUpdateDetailsLink() {
        return this.hasMissingFields && !this.isOnPolicyPage;
    }

    get isOnPolicyPage() {
        try {
            return window.location.pathname.includes(this.recordId);
        } catch (e) {
            return false;
        }
    }

    get policyUrl() {
        return this.recordId ? `/${this.recordId}` : '';
    }

    get bannerMessage() {
        if (!this.isOnQuoteAssist) return '';

        const typeLabel = this.existingQuoteAssistType || 'Quote Assist';
        const prefix = `This policy already has an active ${typeLabel} request.`;

        if (!this.isExistingQuoteAssistClaimed) {
            return `${prefix} The request has not been claimed yet and is pending in the Quote Assist queue.`;
        }

        return `${prefix} The request is currently assigned to ${this.existingQuoteAssistOwnerName}.`;
    }

    // ============================================
    // Submission & Quote Assist Creation
    // ============================================

    async handleSubmit() {
        this.clearMessages();

        try {
            this.isSubmitting = true;
            const hasDocuments = await this.hasSelectedDocuments();

            // Step 1 — Create the Quote Assist request
            await createQuoteAssist({
                quoteAssistData: {
                    policyId: this.recordId,
                    quoteAssistType: this.supportType,
                    assigneeId: this.queueId,
                    turnaroundDate: this.turnaroundDate,
                    carriersRequested: this.carriersRequestedString,
                    requestedById: USER_ID,
                    additionalNotes: this.additionalNotes?.trim() || '',
                },
            });

            // Step 2 — Upload documents (if any)
            if (hasDocuments) {
                this.isUploading = true;
                await this.uploadSupportingDocuments(this.recordId);
                this.isUploading = false;
            }

            const typeLabel = this.supportType || QUOTE_ASSIST_TYPE;
            const template = hasDocuments ? SUCCESS_WITH_DOCS_MESSAGE_TEMPLATE : SUCCESS_MESSAGE_TEMPLATE;
            this.showSuccess(template.replace('{0}', typeLabel));
            this.resetFormFields();

            this.closeTimeoutId = setTimeout(() => {
                this.dispatchClose();
            }, MODAL_CLOSE_DELAY);
        } catch (error) {
            this.showError(this.getErrorMessage(error));
        } finally {
            this.isUploading = false;
            this.isSubmitting = false;
        }
    }

    // ============================================
    // Supporting Document Upload (via ri_documentUploader)
    // ============================================

    hasSelectedDocuments() {
        const uploader = this.template.querySelector('c-ri_document-uploader');
        return uploader ? uploader.checkIfHasFiles() : false;
    }

    async uploadSupportingDocuments(targetPolicyId) {
        const uploader = this.template.querySelector('c-ri_document-uploader');
        if (!uploader) return;

        uploader.recordId = targetPolicyId;
        uploader.objectApiName = 'VRNA__Policy__c';
        await uploader.uploadAllFiles();
    }

    // ============================================
    // Utility - Form Reset & Messaging
    // ============================================

    resetFormFields() {
        this.supportType = QUOTE_ASSIST_TYPE;
        this.turnaroundDate = '';
        this.selectedCarrierPills = [];
        this.additionalNotes = '';
    }

    showError(message) {
        this.errorMessage = message;
        this.successMessage = '';
        this.scrollToMessage();
    }

    showSuccess(message) {
        this.successMessage = message;
        this.errorMessage = '';
        this.scrollToMessage();
    }

    scrollToMessage() {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            const msgEl = this.template.querySelector('.message-box');
            if (msgEl) {
                msgEl.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
            }
        }, 0);
    }

    clearMessages() {
        this.errorMessage = '';
        this.successMessage = '';
    }

    getErrorMessage(error) {
        if (!error) return DEFAULT_ERROR_MESSAGE;
        return error.body?.message || error.message || DEFAULT_ERROR_MESSAGE;
    }
}
