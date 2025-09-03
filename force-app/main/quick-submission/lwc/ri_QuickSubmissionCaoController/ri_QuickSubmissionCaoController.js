import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiQuickSubmissionCAOController extends LightningElement {
    @track accountRecord;
    @track policyRecord;
    @track entryMode = 'manual';

    get isAccountSelectionMode() {
        return this.entryMode === 'existing';
    }
    
    get isManualEntryMode() {
        return this.entryMode === 'manual';
    }

    get manualTabClass() {
        return `tab-button ${this.isManualEntryMode ? 'active' : ''}`;
    }

    get existingTabClass() {
        return `tab-button ${this.isAccountSelectionMode ? 'active' : ''}`;
    }

    handleManualTabClick() {
        this.entryMode = 'manual';
        this.focusActiveTab();
    }

    handleExistingTabClick() {
        this.entryMode = 'existing';
        this.focusActiveTab();
    }

    focusActiveTab() {
        // Focus the active tab for better accessibility
        this.template.querySelector('.tab-button.active')?.focus();
    }

    handleAccountSelectionComplete(event) {
        this.accountRecord = event.detail.account;
        this.policyRecord = event.detail.policy;
        this.confirmCAOComplete();
    }

    handleCaoFormComplete(event) {
        this.accountRecord = event.detail.account;
        this.policyRecord = event.detail.policy;
        this.confirmCAOComplete();
    }

    confirmCAOComplete() {
        this.dispatchEvent(new CustomEvent('caocomplete', {
            detail: {
                account: this.accountRecord,
                policy: this.policyRecord
            }
        }));
    }

    handleShowToast(event) {
        const { title, message, variant } = event.detail;
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }
} 
