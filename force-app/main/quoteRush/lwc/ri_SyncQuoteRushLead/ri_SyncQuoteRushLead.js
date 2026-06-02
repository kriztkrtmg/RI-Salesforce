import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';
import syncQuoteRushLeadInfo from '@salesforce/apex/RI_QuoteRushController.syncQuoteRushLeadInfo';


const POLICY_FIELDS = [
    'VRNA__Policy__c.VRNA__Account__c',
    'VRNA__Policy__c.QuoteRush_LeadId__c',
    'VRNA__Policy__c.VRNA__Policy_Type__c',
    'VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c'
]

export default class Ri_SyncQuoteRushLead extends NavigationMixin(LightningElement) {
    @api recordId;
    // When true, navigate to the policy record on success instead of reloading the current
    // page. Defaults false so existing consumers (e.g. ri_PolicyHeader) keep reloading.
    @api navigateToRecordOnSuccess = false;

    accountId;
    quoteRushLeadId;
    policyType;
    riskState;

    @track isProcessing = false; // Track processing state

    // Getter for overlay CSS class
    get overlayClass() {
        return this.isProcessing ? 'page-loading-overlay' : 'slds-hide';
    }

    @api invoke(){
        // Prevent multiple clicks while processing
        if (this.isProcessing) {
            return;
        }
        this.handleClick();
    }

    @wire(getRecord, {recordId : "$recordId", fields : POLICY_FIELDS})
    wiredPolicyRecord({error, data}){
        if (data) {
            this.accountId = data.fields.VRNA__Account__c.value;
            this.quoteRushLeadId = data.fields.QuoteRush_LeadId__c.value;
            this.policyType = data.fields.VRNA__Policy_Type__c.value;
            this.riskState = data.fields.VRNA__Policy_Issuing_State_picklist__c.value;
        } else if (error) {
            console.error('Error loading policy record.', error);
        }
    }

    handleClick() {
        if(!this.quoteRushLeadId) {
            this.showToast('Error', 'No Quote Rush lead id found for this policy. Please create a Quote Rush lead first.', 'error');
            return;
        }
        // Set processing state to true to show page-level loading
        this.isProcessing = true;
        this.syncQuoteRushLead();
    }

    syncQuoteRushLead() {
        if(!this.accountId || !this.recordId || !this.policyType || !this.quoteRushLeadId) {
            this.showToast('Error', 'Missing required fields. Please check the policy record.', 'error');
            this.isProcessing = false;
            return;
        }
        const payload = {
            accountId: this.accountId,
            policyId: this.recordId,
            policyType: this.policyType,
            leadId: this.quoteRushLeadId,
            state: this.riskState
        }
        syncQuoteRushLeadInfo({params: payload}).then(result => {
            if (result === true) {
                if (this.navigateToRecordOnSuccess && this.recordId) {
                    // Take the user to the policy record to review the synced quotes
                    this.showToast('Success', 'Synced successfully. Opening policy record...', 'success');
                    this[NavigationMixin.Navigate]({
                        type: 'standard__recordPage',
                        attributes: {
                            recordId: this.recordId,
                            objectApiName: 'VRNA__Policy__c',
                            actionName: 'view'
                        }
                    });
                } else {
                    // Default (e.g. policy header): refresh the current page after a short delay
                    this.showToast('Success', 'Synced successfully. Reloading page...', 'success');
                    setTimeout(() => {
                        window.location.reload();
                    }, 3000);
                }
            } else {
                this.showToast('Error', 'Failed to sync Quote Rush lead. Please contact support.', 'error');
            }
        }).catch(error => {
            console.error('Error syncing Quote Rush lead.', error);
            this.showToast('Error', 'An unexpected error occurred while syncing Quote Rush lead.', 'error');
        }).finally(() => {
            this.isProcessing = false;
        });
    }

    // Show a toast message
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant,
                mode: "pester"
            })
        );
    }
}