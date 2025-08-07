import {
    LightningElement,
    api,
    wire
} from 'lwc';
import {
    getRecord
} from 'lightning/uiRecordApi';
import {
    ShowToastEvent
} from 'lightning/platformShowToastEvent';
import claimSubmission from '@salesforce/apex/RI_UnderwriterPipelineController.claimSubmission';
import USER_ID from '@salesforce/user/Id';

// Field imports
import POLICY_FIELD from '@salesforce/schema/Underwriting_Submission__c.Policy__c';

export default class Ri_UnderwritingClaimHandler extends LightningElement {
    @api recordId;
    policyId;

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
        try {
            console.log('handleClaim started for recordId:', this.recordId);

            // Use the Apex method to claim the submission
            await claimSubmission({
                submissionId: this.recordId
            });

            console.log('Claim successful, dispatching claimsuccess event');

            // Dispatch custom event to notify parent component
            this.dispatchEvent(new CustomEvent('claimsuccess', {
                detail: {
                    recordId: this.recordId
                }
            }));

            console.log('claimsuccess event dispatched');

            // Close the modal using custom event
            this.dispatchEvent(new CustomEvent('closemodal'));
        } catch (error) {
            console.error('@@Error:', JSON.stringify(error));
            this.showError('Error updating the submission: ' + (error.body ? error.body.message : error.message));
            // Close the modal using custom event
            this.dispatchEvent(new CustomEvent('closemodal'));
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