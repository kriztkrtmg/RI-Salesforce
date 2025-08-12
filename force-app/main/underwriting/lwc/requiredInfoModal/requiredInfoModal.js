import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference } from 'lightning/navigation';
import getRequiredInformation from '@salesforce/apex/RI_SubmitToUnderwriterController.getRequiredInformation';

/**
 * @description
 *   Lightning Web Component for displaying a modal with required information
 *   from Underwriting_Submission__c records and allowing users to provide responses.
 * @author Navdisha Batra
 * @group Default
 * @last modified on 08-08-2025
 * @last modified by Navdisha Batra
 */
export default class RequiredInfoModal extends LightningElement {
    @api recordId;
    @api isOpen = false;
    
    @track requiredInfo = '';
    @track userResponse = '';
    @track isLoading = false;
    @track hasError = false;
    @track errorMessage = '';
    
    @wire(CurrentPageReference) pageRef;

    /**
     * @description
     *   Lifecycle hook called when component is inserted into the DOM.
     */
    connectedCallback() {
        // Component initialization
    }

    /**
     * @description
     *   Lifecycle hook called after the component is rendered.
     */
    renderedCallback() {
        // Update display if we have data and modal is open
        if (this.requiredInfo && this.showModal) {
            // Use setTimeout to ensure DOM is fully ready
            setTimeout(() => {
                this.updateRequiredInfoDisplay();
            }, 100);
        }
    }

    /**
     * @description
     *   Computed property to get the record ID from multiple sources.
     */
    get computedRecordId() {
        return (
            this.recordId ||
            this.pageRef?.state?.recordId ||
            this.pageRef?.state?.c__recordId
        );
    }

    /**
     * @description
     *   Wire service to fetch required information when recordId changes.
     */
    @wire(getRequiredInformation, { recordId: '$computedRecordId' })
    wiredRequiredInfo({ error, data }) {
        if (data) {
            this.requiredInfo = data || '';
            this.hasError = false;
            this.errorMessage = '';
            
            // Use setTimeout to ensure DOM is ready before updating display
            setTimeout(() => {
                this.updateRequiredInfoDisplay();
            }, 100);
        } else if (error) {
            this.handleError(error);
        }
    }

    /**
     * @description
     *   Updates the required info display with HTML content.
     */
    updateRequiredInfoDisplay() {
        if (this.requiredInfo) {
            const outputElement = this.template.querySelector('.slds-rich-text-editor__output');
            
            if (outputElement) {
                outputElement.innerHTML = this.requiredInfo;
            }
        }
    }

    /**
     * @description
     *   Handles errors from the wire service or other operations.
     * @param error The error object containing error details.
     */
    handleError(error) {
        this.hasError = true;
        this.errorMessage = error.body?.message || error.message || 'An unknown error occurred.';
        this.requiredInfo = '';
        
        // Show toast notification
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error',
                message: this.errorMessage,
                variant: 'error'
            })
        );
    }

    /**
     * @description
     *   Handles the rich text input change event.
     * @param event The change event from the rich text input.
     */
    handleRichTextChange(event) {
        this.userResponse = event.detail.value;
    }

    /**
     * @description
     *   Handles the submit button click event.
     *   Dispatches a custom event with the user's response.
     */
    handleSubmit() {
        if (!this.userResponse || this.userResponse.trim() === '') {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Validation Error',
                    message: 'Please provide a response before submitting.',
                    variant: 'warning'
                })
            );
            return;
        }

        // Dispatch custom event with the user's response
        const submitEvent = new CustomEvent('submitrequiredinfo', {
            detail: {
                recordId: this.computedRecordId,
                response: this.userResponse.trim()
            }
        });
        
        this.dispatchEvent(submitEvent);
        
        // Show success toast
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Response submitted successfully.',
                variant: 'success'
            })
        );
    }

    /**
     * @description
     *   Handles the close button click event.
     *   Dispatches a close event to the parent component.
     */
    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    /**
     * @description
     *   Handles backdrop click to close the modal.
     * @param event The click event from the backdrop.
     */
    handleBackdropClick(event) {
        if (event.target.classList.contains('modal-backdrop')) {
            this.handleClose();
        }
    }

    /**
     * @description
     *   Computed property to determine if the submit button should be disabled.
     * @returns {boolean} True if submit should be disabled.
     */
    get isSubmitDisabled() {
        return !this.userResponse || this.userResponse.trim() === '' || this.hasError;
    }

    /**
     * @description
     *   Computed property to determine if the modal should be shown.
     * @returns {boolean} True if modal should be visible.
     */
    get showModal() {
        return this.isOpen;
    }
} 