import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue, getRecordNotifyChange } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getPaymentConfirmationHistory from '@salesforce/apex/RI_PaymentConfirmationController.getPaymentConfirmationHistory';
import savePaymentConfirmation from '@salesforce/apex/RI_PaymentConfirmationController.savePaymentConfirmation';

import POLICY_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.Id';
import RENEWAL_PAYMENT_CONFIRMED_FIELD from '@salesforce/schema/VRNA__Policy__c.Renewal_Payment_Confirmed__c';

const POLICY_FIELDS = [POLICY_ID_FIELD, RENEWAL_PAYMENT_CONFIRMED_FIELD];

const BADGE_CONFIRMED = 'payment-history-badge payment-history-badge-confirmed';
const BADGE_UNCONFIRMED = 'payment-history-badge payment-history-badge-unconfirmed';

const MODAL_CLOSE_AFTER_SAVE_MS = 3000;

export default class Ri_UpdatePaymentConfirmation extends LightningElement {
    @api recordId;
    @api hideCard = false;

    @track openModal = false;
    @track policyReady = false;
    @track renewalPaymentConfirmed = false;
    @track notes = '';
    @track historyList = [];
    @track isSaving = false;

    _closeModalAfterSaveTimeoutId;

    disconnectedCallback() {
        this.clearAutoCloseModalTimeout();
    }

    clearAutoCloseModalTimeout() {
        if (this._closeModalAfterSaveTimeoutId !== undefined) {
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            window.clearTimeout(this._closeModalAfterSaveTimeoutId);
            this._closeModalAfterSaveTimeoutId = undefined;
        }
    }

    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredRecord({ error, data }) {
        if (data) {
            this.policyReady = true;
            this.renewalPaymentConfirmed = getFieldValue(data, RENEWAL_PAYMENT_CONFIRMED_FIELD) === true;
        } else {
            this.policyReady = false;
        }
    }

    get hasHistory() {
        return this.historyList && this.historyList.length > 0;
    }

    handleOpen() {
        if (this.recordId) {
            this.clearAutoCloseModalTimeout();
            this.notes = '';
            this.openModal = true;
            this.loadHistory();
        }
    }

    async loadHistory() {
        if (!this.recordId) return;
        try {
            const raw = await getPaymentConfirmationHistory({ policyId: this.recordId });
            this.historyList = (raw || []).map((row) => ({
                id: row.id,
                createdDate: row.createdDate || '',
                createdByName: row.createdByName || '',
                notes: row.notes || '',
                badgeClass: row.confirmed === true ? BADGE_CONFIRMED : BADGE_UNCONFIRMED,
                statusLabel: row.confirmed === true ? 'Confirmed' : 'Unconfirmed'
            }));
        } catch (e) {
            this.historyList = [];
        }
    }

    handleConfirmedChange(event) {
        this.renewalPaymentConfirmed = event.target.checked;
    }

    handleNotesChange(event) {
        this.notes = event.target.value || '';
    }

    /**
     * Native textarea value={notes} does not always re-sync when notes is cleared in JS after the user has typed.
     */
    clearNotesFieldDom() {
        Promise.resolve().then(() => {
            const el = this.template.querySelector('.payment-notes-input');
            if (el) {
                el.value = '';
            }
        });
    }

    handleOverlayClick(event) {
        if (event.target.classList.contains('payment-modal-overlay')) {
            this.handleCloseModal();
        }
    }

    handleContainerClick(event) {
        event.stopPropagation();
    }

    handleCloseModal() {
        this.clearAutoCloseModalTimeout();
        this.openModal = false;
        this.isSaving = false;
    }

    async handleSave() {
        if (!this.recordId || this.isSaving) return;
        this.isSaving = true;
        try {
            await savePaymentConfirmation({
                policyId: this.recordId,
                confirmed: this.renewalPaymentConfirmed,
                notes: this.notes || ''
            });
            getRecordNotifyChange([{ recordId: this.recordId }]);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: this.renewalPaymentConfirmed ? 'Payment received.' : 'Payment not received.',
                    variant: 'success'
                })
            );
            this.notes = '';
            this.clearNotesFieldDom();
            await this.loadHistory();
            this.clearAutoCloseModalTimeout();
            // eslint-disable-next-line @lwc/lwc/no-async-operation
            this._closeModalAfterSaveTimeoutId = window.setTimeout(() => {
                this._closeModalAfterSaveTimeoutId = undefined;
                this.openModal = false;
                this.isSaving = false;
            }, MODAL_CLOSE_AFTER_SAVE_MS);
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error?.body?.message || error?.message || 'Error updating payment confirmation.',
                    variant: 'error'
                })
            );
        } finally {
            this.isSaving = false;
        }
    }
}
