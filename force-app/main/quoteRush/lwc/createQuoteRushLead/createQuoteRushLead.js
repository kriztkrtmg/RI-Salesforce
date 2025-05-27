import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import getQuoteRushLeadId from '@salesforce/apex/RI_QuoteRush_Controller.getQuoteRushLeadId';
import POLICY_QUOTERUSH_LEADID_FIELD from '@salesforce/schema/VRNA__Policy__c.QuoteRush_LeadId__c';
import ACCOUNT_QUOTERUSH_LEADID_FIELD from '@salesforce/schema/Account.QuoteRush_LeadId__c';

const POLICY_FIELDS = [
    'VRNA__Policy__c.VRNA__Account__c',
    'VRNA__Policy__c.VRNA__Account__r.QuoteRush_LeadId__c',
    'VRNA__Policy__c.QuoteRush_LeadId__c'
]

const QUOTE_RUSH_BASE_URL = 'https://web.quoterush.com/qr-lead.php?Lead=';

export default class CreateQuoteRushLead extends LightningElement {
    @api recordId;
    accountId;
    
    @track accountHasQRLeadId = false;
    @track policyHasQRLeadId = false;
    @track isProcessing = false; // Track processing state
    policyQRLeadId;
    accountQRLeadId;
    quoteRushLeadId;  // The single source of truth for the QR Lead ID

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
            this.accountQRLeadId = data.fields.VRNA__Account__r.value.fields.QuoteRush_LeadId__c.value;
            this.policyQRLeadId = data.fields.QuoteRush_LeadId__c.value;
            this.accountHasQRLeadId = !!this.accountQRLeadId;
            this.policyHasQRLeadId = !!this.policyQRLeadId;
        } else if (error) {
            console.error('Error loading policy record.', error);
        }
    }

    handleClick() {
        if(!this.accountId) {
            this.showToast('Error', 'No Account found for this policy', 'error');
            return;
        }
        
        // Set processing state to true to prevent multiple clicks
        this.isProcessing = true;
        
        if(this.policyHasQRLeadId) {
            // If the policy has a QR Lead ID, use it
            this.quoteRushLeadId = this.policyQRLeadId;
            this.updateRecords()
                .then(() => this.openQuoteRushUrl())
                .finally(() => {
                    // Reset processing state when complete
                    this.isProcessing = false;
                });
        } else if(this.accountHasQRLeadId) {
            // If the account has a QR Lead ID, use it
            this.quoteRushLeadId = this.accountQRLeadId;
            this.updateRecords()
                .then(() => this.openQuoteRushUrl())
                .finally(() => {
                    // Reset processing state when complete
                    this.isProcessing = false;
                });
        } else {
            // If the policy and account don't have a QR Lead ID, create a new one
            this.createQuoteRushLead();
        }
    }

    // Create a new QuoteRush Lead if the policy and account don't have a QR Lead ID
    createQuoteRushLead(){
        getQuoteRushLeadId({accountId : this.accountId})
        .then(result => {
            if (result) {
                this.quoteRushLeadId = result;
                return this.updateRecords();
            } else {
                this.showToast('Error', 'Failed to create QuoteRush Lead', 'error');
                return Promise.reject('No result from getQuoteRushLeadId');
            }
        })
        .then(() => {
            this.openQuoteRushUrl();
        })
        .catch(error => {
            console.error('Error creating QuoteRush Lead.', error);
        })
        .finally(() => {
            // Reset processing state when complete
            this.isProcessing = false;
        });
    }

    openQuoteRushUrl() {
        const url = `${QUOTE_RUSH_BASE_URL}${this.quoteRushLeadId}`;
        try {
            window.open(url, "_blank");
        } catch (error) {
            this.showToast('Failed to open QuoteRush Lead', 'Failed to redirect to QuoteRush url.', 'error');
        }
    }

    // Update the policy and account records with the new QuoteRush Lead ID
    updateRecords() {
        if (!this.quoteRushLeadId) {
            this.showToast('Error', 'No QuoteRush Lead ID available', 'error');
            return Promise.reject('No QuoteRush Lead ID available for update');
        }
        
        const promises = [];
        
        // Only update the policy record if it doesn't already have a lead ID
        if (!this.policyHasQRLeadId) {
            const policyPromise = updateRecord({
                fields: {
                    [POLICY_QUOTERUSH_LEADID_FIELD.fieldApiName]: this.quoteRushLeadId,
                    Id: this.recordId
                }
            })
            .then(() => {
                this.policyHasQRLeadId = true;
                this.policyQRLeadId = this.quoteRushLeadId;
            })
            .catch(error => {
                console.error('Error updating Policy QuoteRush Lead ID', error);
                return Promise.reject(error);
            });
            
            promises.push(policyPromise);
        }
        
        // Only update the account record if it doesn't already have a lead ID
        if (!this.accountHasQRLeadId) {
            const accountPromise = updateRecord({
                fields: {
                    [ACCOUNT_QUOTERUSH_LEADID_FIELD.fieldApiName]: this.quoteRushLeadId,
                    Id: this.accountId
                }
            })
            .then(() => {
                this.accountHasQRLeadId = true;
                this.accountQRLeadId = this.quoteRushLeadId;
            })
            .catch(error => {
                console.error('Error updating Account QuoteRush Lead ID', error);
                return Promise.reject(error);
            });
            
            promises.push(accountPromise);
        }
        
        // Return a promise that resolves when all updates are complete
        return Promise.all(promises);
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