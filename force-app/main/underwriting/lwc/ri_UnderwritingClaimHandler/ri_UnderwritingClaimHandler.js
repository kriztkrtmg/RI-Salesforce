import {
    LightningElement,
    api,
    wire,
    track
} from 'lwc';
import {
    getRecord
} from 'lightning/uiRecordApi';
import {
    ShowToastEvent
} from 'lightning/platformShowToastEvent';
import claimSubmission from '@salesforce/apex/RI_UnderwriterPipelineController.claimSubmission';
import POLICY_FIELD from '@salesforce/schema/Underwriting_Submission__c.Policy__c';
import CLAIMED_FIELD from '@salesforce/schema/Underwriting_Submission__c.Claimed__c';
import OWNER_FIELD from '@salesforce/schema/Underwriting_Submission__c.OwnerId';
import STATUS_FIELD from '@salesforce/schema/Underwriting_Submission__c.Status__c';
import USER_ID from '@salesforce/user/Id';
import { updateRecord } from 'lightning/uiRecordApi';

export default class Ri_UnderwritingClaimHandler extends LightningElement {
    @api recordId;
    policyId;
    @track isLoading = false;

    @wire(getRecord, {
        recordId: '$recordId',
        fields: [POLICY_FIELD]
    })
    wiredSubmission({
        error,
        data
    }) {
        if (data) {
            this.policyId = data.fields[POLICY_FIELD.fieldApiName].value;
        } else if (error) {
            console.error('Error loading submission:', error);
            this.showError('Error loading submission: ' + error.message);
        }
    }

    async handleClaim() {
        this.isLoading = true;
        try {
            console.log('handleClaim started for recordId:', this.recordId);

            // Use the Apex method to claim the submission
            await claimSubmission({
                submissionId: this.recordId
            });
            console.log('Claim successful, dispatching claimsuccess event');

            const submissionFields = {};
            submissionFields['Id'] = this.recordId;
            submissionFields[CLAIMED_FIELD.fieldApiName] = true;
            submissionFields[OWNER_FIELD.fieldApiName] = USER_ID;
            submissionFields[STATUS_FIELD.fieldApiName] = 'Accepted';

            await updateRecord({ fields: submissionFields });
            console.log('Submission updated');

            console.log('Claim successful, dispatching claimsuccess event');

            // Dispatch custom event to notify parent component
            this.dispatchEvent(new CustomEvent('claimsuccess', {
                detail: {
                    recordId: this.recordId
                },
                bubbles: true,
                composed: true
            }));

            console.log('claimsuccess event dispatched');
        } catch (error) {
            console.error('@@Error:', JSON.stringify(error));
            this.showError('Error updating the submission: ' + (error.body ? error.body.message : error.message));
            // Close the modal using custom event
            this.dispatchEvent(new CustomEvent('closemodal'));
        } finally {
            this.isLoading = false;
        }
    }

    showError(message) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: message,
                variant: 'error'
            })
        );
        // Close the modal using custom event
        this.dispatchEvent(new CustomEvent('closemodal'));
    }
}