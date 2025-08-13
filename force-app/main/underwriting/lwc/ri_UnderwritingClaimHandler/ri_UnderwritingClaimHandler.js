import { LightningElement, api, wire } from 'lwc';
import { getRecord, updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import USER_ID from '@salesforce/user/Id';

// Field imports
import CLAIMED_FIELD from '@salesforce/schema/Underwriting_Submission__c.Claimed__c';
import OWNER_FIELD from '@salesforce/schema/Underwriting_Submission__c.OwnerId';
import STATUS_FIELD from '@salesforce/schema/Underwriting_Submission__c.Status__c';
import POLICY_FIELD from '@salesforce/schema/Underwriting_Submission__c.Policy__c';
// import SUB_PRODUCER_2_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Sub_Producer_2__c';

export default class Ri_UnderwritingClaimHandler extends LightningElement {
    @api recordId;
    policyId;
    loading = false;

    get continueButtonLabel() {
        return this.loading ? 'Processing...' : 'Continue';
    }

    @wire(getRecord, { recordId: '$recordId', fields: [POLICY_FIELD] })
    wiredSubmission({ error, data }) {
        if (data) {
            this.policyId = data.fields[POLICY_FIELD.fieldApiName].value;
        } else if (error) {
            console.error('Error loading submission:', error);
            this.showError('Error loading submission: ' + error.message);
        }
    }

    async handleClaim() {
        this.loading = true;
        
        try {
            // TODO Update Policy once we know the field
            // if (this.policyId) {
            //     try {
            //         const policyFields = {};
            //         policyFields['Id'] = this.policyId;
            //         policyFields[SUB_PRODUCER_2_FIELD.fieldApiName] = USER_ID;
            //         await updateRecord({ fields: policyFields });
            //     } catch (policyError) {
            //         console.error('@@Error:', JSON.stringify(policyError));
            //         this.showError('Submission update failed due to policy: ' + (policyError.body ? policyError.body.message : policyError.message));
            //         this.dispatchEvent(new CloseActionScreenEvent());
            //     }
            // }

            // Update Underwriting Submission
            const submissionFields = {};
            submissionFields['Id'] = this.recordId;
            submissionFields[CLAIMED_FIELD.fieldApiName] = true;
            submissionFields[OWNER_FIELD.fieldApiName] = USER_ID;
            submissionFields[STATUS_FIELD.fieldApiName] = 'Reviewing';

            await updateRecord({ fields: submissionFields });

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Submission claimed!',
                    variant: 'success'
                })
            );
            
            // Dispatch custom event to notify parent component
            this.dispatchEvent(new CustomEvent('claimsuccess', {
                detail: { recordId: this.recordId }
            }));
            
            this.dispatchEvent(new CloseActionScreenEvent());
            
        } catch (error) {
            console.error('@@Error:', JSON.stringify(error));
            this.showError('Error updating the submission: ' + (error.body ? error.body.message : error.message));
            this.dispatchEvent(new CloseActionScreenEvent());
        } finally {
            this.loading = false;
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
        this.dispatchEvent(new CloseActionScreenEvent());
    }
}