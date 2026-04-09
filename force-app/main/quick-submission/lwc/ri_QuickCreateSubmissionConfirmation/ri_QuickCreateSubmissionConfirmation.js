import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue, updateRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import getDocumentItems from '@salesforce/apex/RI_DocumentItemController.getDocumentItems';
import BINDING_CONSENT_FIELD from '@salesforce/schema/VRNA__Policy__c.Binding_Consent_Provided__c';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';

import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import CARRIER_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Issuing_Carrier__r.Name';
import EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import PREMIUM_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Initial_Premium_Amount__c';
import BILLING_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Type__c';
import PAYMENT_METHOD_FIELD from '@salesforce/schema/VRNA__Policy__c.Payment_Type__c';
import PAY_MODE_FIELD from '@salesforce/schema/VRNA__Policy__c.Pay_Mode__c';
import INITIAL_AMOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.Initial_Amount_Collected__c';
import BILLED_VIA_BROKER_FIELD from '@salesforce/schema/VRNA__Policy__c.Billed_Via_Broker__c';
import BILLING_COMPANY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__r.Name';
import AGENCY_CODE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Agency_Code__c';
import UW_CONTACT_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.UW_Contact__r.Name';
import POST_BIND_FIELD from '@salesforce/schema/VRNA__Policy__c.Post_Bind_Inspection_Required__c';

const POLICY_FIELDS = [
    STATUS_FIELD, POLICY_NUMBER_FIELD, POLICY_TYPE_FIELD, CARRIER_NAME_FIELD, EFFECTIVE_DATE_FIELD,
    EXPIRATION_DATE_FIELD, PREMIUM_AMOUNT_FIELD, BILLING_TYPE_FIELD,
    PAYMENT_METHOD_FIELD, PAY_MODE_FIELD, INITIAL_AMOUNT_FIELD,
    BILLED_VIA_BROKER_FIELD, BILLING_COMPANY_NAME_FIELD,
    AGENCY_CODE_FIELD, UW_CONTACT_NAME_FIELD, POST_BIND_FIELD
];

const EMPTY_VALUE = '—';

export default class Ri_QuickCreateSubmissionConfirmation extends LightningElement {
    @api account;
    @api policy;
    @api hasBillingRecord = false;

    @track consentAgreed = false;
    @track isSubmitting = false;
    @track documents = [];
    @track isLoadingDocs = true;

    get policyId() {
        return this.policy?.Id;
    }

    @wire(getRecord, { recordId: '$policyId', fields: POLICY_FIELDS })
    wiredPolicyRecord;

    connectedCallback() {
        this.loadDocuments();
    }

    async loadDocuments() {
        try {
            const items = await getDocumentItems({
                parentId: this.policy.Id,
                parentType: 'Policy'
            });
            this.documents = (items || []).filter(
                doc => doc.Uploaded_File_Name__c || doc.Status__c === 'Uploaded'
            );
        } catch (error) {
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true, composed: true,
                detail: { title: 'Error', message: 'Failed to load documents' }
            }));
        } finally {
            this.isLoadingDocs = false;
        }
    }

    // ── Policy Field Getters ────────────────────────────

    get policyType() {
        return this._field(POLICY_TYPE_FIELD) || EMPTY_VALUE;
    }

    get carrier() {
        return this._field(CARRIER_NAME_FIELD) || EMPTY_VALUE;
    }

    get effectiveDate() {
        return this._formatDate(this._field(EFFECTIVE_DATE_FIELD));
    }

    get expirationDate() {
        return this._formatDate(this._field(EXPIRATION_DATE_FIELD));
    }

    get policyNumber() {
        return this._field(POLICY_NUMBER_FIELD) || EMPTY_VALUE;
    }

    // ── Billing Field Getters ───────────────────────────

    get billingType() {
        return this._field(BILLING_TYPE_FIELD) || EMPTY_VALUE;
    }

    get paymentMethod() {
        return this._field(PAYMENT_METHOD_FIELD) || EMPTY_VALUE;
    }

    get payMode() {
        return this._field(PAY_MODE_FIELD) || EMPTY_VALUE;
    }

    get initialAmountCollected() {
        return this._formatCurrency(this._field(INITIAL_AMOUNT_FIELD));
    }

    get billedViaBroker() {
        const val = this._field(BILLED_VIA_BROKER_FIELD);
        if (val === true || val === 'Yes') return 'Yes';
        if (val === false || val === 'No') return 'No';
        return EMPTY_VALUE;
    }

    get billingCompany() {
        return this._field(BILLING_COMPANY_NAME_FIELD) || EMPTY_VALUE;
    }

    get initialPremiumAmount() {
        return this._formatCurrency(this._field(PREMIUM_AMOUNT_FIELD));
    }

    get agencyCode() {
        return this._field(AGENCY_CODE_FIELD) || EMPTY_VALUE;
    }

    get uwContact() {
        return this._field(UW_CONTACT_NAME_FIELD) || EMPTY_VALUE;
    }

    get postBindInspection() {
        const val = this._field(POST_BIND_FIELD);
        if (val === true || val === 'Yes') return 'Yes';
        if (val === false || val === 'No') return 'No';
        return EMPTY_VALUE;
    }

    // ── Documents ───────────────────────────────────────

    get hasDocuments() {
        return this.documents.length > 0;
    }

    get documentRows() {
        const rows = [];
        const cols = 5;
        for (let i = 0; i < this.documents.length; i += cols) {
            rows.push({
                key: `row-${i}`,
                items: this.documents.slice(i, i + cols).map(doc => ({
                    key: doc.Id,
                    label: doc.Document_Type__c || doc.Agent_Document_Label__c || 'Document',
                    fileName: doc.Uploaded_File_Name__c || 'Unknown file'
                }))
            });
        }
        return rows;
    }

    // ── Consent Conditions ──────────────────────────────

    get isBillingCompleted() {
        return this.hasBillingRecord;
    }

    get isMinimumEarnedPremiumMet() {
        const initial = this._field(INITIAL_AMOUNT_FIELD);
        const premium = this._field(PREMIUM_AMOUNT_FIELD);
        if (!premium || premium <= 0) return false;
        return initial >= (premium * 0.25);
    }

    get areDocumentsComplete() {
        if (this.isLoadingDocs) return false;
        return this.documents.length > 0;
    }

    get allConditionsMet() {
        return this.isBillingCompleted &&
               this.isMinimumEarnedPremiumMet &&
               this.areDocumentsComplete;
    }

    get canConfirm() {
        return this.requiresBindingConsent ? this.consentAgreed : true;
    }

    get cannotConfirm() {
        return !this.canConfirm || this.isSubmitting;
    }

    // Visible only when Agency + billing (same visibility logic as binding consent modal)
    get requiresBindingConsent() {
        return this.hasBillingRecord && this._field(BILLING_TYPE_FIELD) === 'Agency';
    }

    get isDataLoaded() {
        return this.wiredPolicyRecord?.data && !this.isLoadingDocs;
    }

    // ── Event Handlers ──────────────────────────────────

    handleConsentChange(event) {
        this.consentAgreed = event.target.checked;
    }

    async handleConfirmSubmission() {
        if (this.requiresBindingConsent && !this.consentAgreed) {
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true, composed: true,
                detail: {
                    title: 'Consent Required',
                    message: 'Please agree to the consent before confirming submission.'
                }
            }));
            return;
        }

        try {
            this.isSubmitting = true;
            const statusResult = await this._updatePolicyStatusToWritten();
            if (statusResult.errorMessage) {
                // Still proceed to Success page; parent will pass isPending so Success shows warning
                this.dispatchEvent(new CustomEvent('confirmsubmission', {
                    detail: {
                        success: true,
                        isPending: true,
                        message: statusResult.errorMessage
                    }
                }));
                return;
            }
            this.dispatchEvent(new CustomEvent('confirmsubmission', {
                detail: { success: true }
            }));
        } catch (error) {
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true, composed: true,
                detail: {
                    title: 'Save Error',
                    message: 'Failed to complete submission: ' + this._extractErrorMessage(error)
                }
            }));
        } finally {
            this.isSubmitting = false;
        }
    }

    async _updatePolicyStatusToWritten() {
        try {
            const fields = {
                Id: this.policy.Id,
                [STATUS_FIELD.fieldApiName]: 'Written (Sold)',
                'VRNA__Billing_Company__c': this.policy.VRNA__Billing_Company__c,
                [BINDING_CONSENT_FIELD.fieldApiName]: this.consentAgreed
            };
            await updateRecord({ fields });

            // Re-fetch to detect silent status changes by triggers (e.g. RI_Policy_WrittenRestriction)
            await refreshApex(this.wiredPolicyRecord);
            const actualStatus = getFieldValue(this.wiredPolicyRecord.data, STATUS_FIELD);
            if (actualStatus === 'Pending') {
                return {
                    status: 'Pending',
                    errorMessage: 'Policy moved to Pending due to incomplete billing setup for Agency Annual policies.'
                };
            }

            return { status: 'Written (Sold)' };
        } catch (error) {
            const fallbackFields = {
                Id: this.policy.Id,
                [STATUS_FIELD.fieldApiName]: 'Pending',
                'VRNA__Billing_Company__c': this.policy.VRNA__Billing_Company__c
            };
            await updateRecord({ fields: fallbackFields });
            return {
                status: 'Pending',
                errorMessage: this._extractErrorMessage(error)
            };
        }
    }

    handleBackClick() {
        this.dispatchEvent(new CustomEvent('backclick'));
    }

    handleSaveAndExit() {
        this.dispatchEvent(new CustomEvent('saveandexit'));
    }

    handleEditPolicyBilling() {
        this.dispatchEvent(new CustomEvent('editstep', { detail: { step: 0 } }));
    }

    handleEditDocuments() {
        this.dispatchEvent(new CustomEvent('editstep', { detail: { step: 1 } }));
    }

    // ── Helpers ─────────────────────────────────────────

    _field(fieldRef) {
        if (this.wiredPolicyRecord?.data) {
            return getFieldValue(this.wiredPolicyRecord.data, fieldRef);
        }
        return null;
    }

    _formatDate(val) {
        if (!val) return EMPTY_VALUE;
        const d = new Date(val + 'T00:00:00');
        const mm = String(d.getMonth() + 1).padStart(2, '0');
        const dd = String(d.getDate()).padStart(2, '0');
        return `${mm}/${dd}/${d.getFullYear()}`;
    }

    _formatCurrency(val) {
        if (val == null) return EMPTY_VALUE;
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 0,
            maximumFractionDigits: 0
        }).format(val);
    }

    _extractErrorMessage(error) {
        if (!error) return 'An unknown error occurred';
        if (typeof error === 'string') return error;
        if (error.body?.pageErrors?.length > 0) {
            return error.body.pageErrors.map(e => e.message).join(', ');
        }
        if (error.body?.output?.errors?.length > 0) {
            return error.body.output.errors.map(e => e.message).join(', ');
        }
        if (error.body?.message) return error.body.message;
        if (error.message) return error.message;
        return 'An unknown error occurred';
    }
}
