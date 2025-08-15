import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
import { CurrentPageReference } from 'lightning/navigation';
import checkSubmissionStatus from '@salesforce/apex/RI_SubmitToUnderwriterController.checkSubmissionStatus';
import submitRequiredInformation from '@salesforce/apex/RI_SubmitToUnderwriterController.submitRequiredInformation';
import updateRequiredInformationResponse from '@salesforce/apex/RI_SubmitToUnderwriterController.updateRequiredInformationResponse';

/**
 * @description
 *   Smart component that determines which modal to open based on policy submission status.
 *   If Underwriting_Submission__c exists and policy status ≠ "Completed" → opens requiredInfoModal
 *   If no submission exists → opens riSubmitToUnderwriterModal
 * @author Navdisha Batra
 * @group Underwriting
 * @last modified on 08-08-2025
 * @last modified by Navdisha Batra
 */
export default class RI_SmartSubmitToUnderwriter extends LightningElement {
    @api recordId;
    @track isLoading = true;
    @track hasError = false;
    @track errorMessage = '';
    @track showRequiredInfoModal = false;
    @track showSubmitToUnderwriterModal = false;
    @track submissionData = null;
    @wire(CurrentPageReference) pageRef; // what's in the URL/state

    get computedRecordId() {
        // The Quick Action injection, or fallback to URL param
        return (
            this.recordId ||
            this.pageRef?.state?.recordId ||
            this.pageRef?.state?.c__recordId
        );
    }

    /**
     * @description
     *   Component lifecycle method - checks submission status when component loads.
     */
    connectedCallback() {
        console.log('=== ri_SmartSubmitToUnderwriter connectedCallback ===');
        console.log('Record ID:', this.recordId);
        console.log('Computed Record ID:', this.computedRecordId);
        this.checkSubmissionStatus();
    }

    /**
     * @description
     *   Checks the submission status for the current policy and determines which modal to show.
     */
    async checkSubmissionStatus() {
        console.log('=== checkSubmissionStatus START ===');
        const recordId = this.computedRecordId;
        console.log('Computed Record ID:', recordId);
        
        if (!recordId) {
            console.log('ERROR: No policy record ID provided');
            this.handleError('No policy record ID provided.');
            return;
        }

        try {
            console.log('Setting loading state...');
            this.isLoading = true;
            this.hasError = false;
            
            console.log('Calling Apex method checkSubmissionStatus...');
            const result = await checkSubmissionStatus({ policyId: recordId });
            console.log('Apex method result:', result);
            console.log('Submission status:', result.submissionStatus);
            
            if (result.hasSubmission && result.submissionStatus === 'Needs Info') {
                console.log('Showing required info modal - status is "Needs Info"');
                // Show required info modal
                this.submissionData = {
                    recordId: result.submissionId,
                    policyId: recordId
                };
                this.showRequiredInfoModal = true;
            } else if (!result.hasSubmission) {
                console.log('Showing submit to underwriter modal');
                // Show submit to underwriter modal
                this.showSubmitToUnderwriterModal = true;
            } else {
                console.log('Policy has submission but status is not "Needs Info", showing info message');
                // Policy has submission but status is not "Needs Info", show message
                this.showToast('Information', 'This policy has already been submitted to underwriters.', 'info');
                this.closeAction();
            }
            
        } catch (error) {
            console.log('ERROR in checkSubmissionStatus:', error);
            console.log('Error body:', error.body);
            console.log('Error message:', error.message);
            this.handleError(error);
        } finally {
            console.log('Setting loading to false');
            this.isLoading = false;
        }
        console.log('=== checkSubmissionStatus END ===');
    }

    /**
     * @description
     *   Handles the submitrequiredinfo event from the requiredInfoModal.
     * @param event The custom event with submission details.
     */
    async handleSubmitRequiredInfo(event) {
        const { recordId, policyId, response } = event.detail;
        
        try {
            // Call the Apex method to update only the submission status (not the policy status)
            await updateRequiredInformationResponse({
                submissionId: recordId,
                response: response
            });
            
            // Show success message
            this.showToast('Success', 'Required information has been submitted successfully. Submission status updated to "Resubmitted".', 'success');
            
            // Close the modal and refresh the page
            this.closeAction();
            
            // Notify record change to refresh the page
            getRecordNotifyChange([{ recordId: this.computedRecordId }]);
            
        } catch (error) {
            console.error('Error submitting required information:', error);
            this.showToast('Error', 'Failed to submit required information: ' + (error.body?.message || error.message), 'error');
        }
    }

    /**
     * @description
     *   Handles the close event from the requiredInfoModal.
     */
    handleCloseRequiredInfoModal() {
        this.showRequiredInfoModal = false;
        this.closeAction();
    }

    /**
     * @description
     *   Handles the close event from the submitToUnderwriterModal.
     */
    handleCloseSubmitToUnderwriterModal() {
        this.showSubmitToUnderwriterModal = false;
        this.closeAction();
    }

    /**
     * @description
     *   Handles the success event from the submitToUnderwriterModal.
     */
    handleSubmitToUnderwriterSuccess() {
        this.showToast('Success', 'Policy has been submitted to underwriters successfully.', 'success');
        this.closeAction();
        
        // Notify record change to refresh the page
        getRecordNotifyChange([{ recordId: this.computedRecordId }]);
    }

    /**
     * @description
     *   Closes the action screen.
     */
    closeAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    /**
     * @description
     *   Handles errors and displays them to the user.
     * @param error The error object or message.
     */
    handleError(error) {
        console.log('=== handleError START ===');
        console.log('Error object:', error);
        console.log('Error body:', error.body);
        console.log('Error message:', error.message);
        
        this.hasError = true;
        this.errorMessage = error.body?.message || error.message || 'An unknown error occurred.';
        console.log('Final error message:', this.errorMessage);
        
        this.showToast('Error', this.errorMessage, 'error');
        this.closeAction();
        console.log('=== handleError END ===');
    }

    /**
     * @description
     *   Shows a toast notification.
     * @param title The toast title.
     * @param message The toast message.
     * @param variant The toast variant (success, error, warning, info).
     */
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }

    /**
     * @description
     *   Computed property to determine if any modal should be shown.
     * @returns {boolean} True if a modal should be visible.
     */
    get showAnyModal() {
        return this.showRequiredInfoModal || this.showSubmitToUnderwriterModal;
    }
} 