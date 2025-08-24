import { LightningElement, track } from 'lwc';
export default class RiQuickSubmissionCAOController extends LightningElement {
    accountRecord;
    policyRecord;
    @track entryMode = 'manual';

    get entryModeOptions() {
        return [
            { label: 'Create a new account', value: 'manual' },
            { label: 'Start with an existing account', value: 'existing' }
        ];
    }

    get isAccountSelectionMode() {
        return this.entryMode === 'existing';
    }
    get isManualEntryMode() {
        return this.entryMode === 'manual';
    }

    handleEntryModeChange(event) {
        this.entryMode = event.detail.value;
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


} 
