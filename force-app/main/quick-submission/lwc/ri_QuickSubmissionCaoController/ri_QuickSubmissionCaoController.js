import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiQuickSubmissionCAOController extends LightningElement {
    @track accountRecord;
    @track policyRecord;
    
    // Account selection properties
    @track selectedAccountId = null;
    @track selectedAccount = null;

    get hasSelectedAccount() {
        return this.selectedAccountId !== null && this.selectedAccountId !== undefined;
    }

    handleAccountSelected(event) {
        console.log('Account selected:', event.detail);
        this.selectedAccountId = event.detail.selectedAccountId;
        this.selectedAccount = event.detail.account;
        
        // Clear previous records when account changes
        this.accountRecord = null;
        this.policyRecord = null;
    }

    handleAccountDeselected(event) {
        console.log('Account deselected:', event.detail);
        this.selectedAccountId = null;
        this.selectedAccount = null;
        
        // Clear previous records when account is deselected
        this.accountRecord = null;
        this.policyRecord = null;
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

    handleSwitchToAccountSelection(event) {
        console.log('Switching to account selection with preselected account:', event.detail);
        
        // Set the selected account data from the form
        this.selectedAccountId = event.detail.preselectedAccountId;
        this.selectedAccount = event.detail.preselectedAccount;
        
        // Clear form data
        this.accountRecord = null;
        this.policyRecord = null;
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
