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
    @api policyId;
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
        console.log('=== requiredInfoModal connectedCallback ===');
        console.log('Component initialized');
        console.log('Initial recordId:', this.recordId);
        console.log('Initial isOpen:', this.isOpen);
    }

    /**
     * @description
     *   Lifecycle hook called after the component is rendered.
     */
    renderedCallback() {
        console.log('=== requiredInfoModal renderedCallback ===');
        console.log('Component rendered, requiredInfo:', this.requiredInfo);
        console.log('showModal:', this.showModal);
        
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
        const computedId = (
            this.recordId ||
            this.pageRef?.state?.recordId ||
            this.pageRef?.state?.c__recordId
        );
        console.log('=== requiredInfoModal computedRecordId ===');
        console.log('this.recordId:', this.recordId);
        console.log('this.pageRef?.state?.recordId:', this.pageRef?.state?.recordId);
        console.log('this.pageRef?.state?.c__recordId:', this.pageRef?.state?.c__recordId);
        console.log('Computed ID:', computedId);
        console.log('PageRef state:', this.pageRef?.state);
        return computedId;
    }

    /**
     * @description
     *   Wire service to fetch required information when recordId changes.
     */
    @wire(getRequiredInformation, { recordId: '$computedRecordId' })
    wiredRequiredInfo({ error, data }) {
        console.log('=== requiredInfoModal wiredRequiredInfo ===');
        console.log('Record ID being used:', this.computedRecordId);
        console.log('isOpen:', this.isOpen);
        console.log('showModal:', this.showModal);
        
        if (data) {
            console.log('Data received:', data);
            this.requiredInfo = data || '';
            this.hasError = false;
            this.errorMessage = '';
            
            // Use setTimeout to ensure DOM is ready before updating display
            setTimeout(() => {
                this.updateRequiredInfoDisplay();
            }, 100);
        } else if (error) {
            console.log('Error received:', error);
            this.handleError(error);
        } else {
            console.log('No data or error - wire service called but no response yet');
        }
    }

    /**
     * @description
     *   Updates the required info display with HTML content.
     */
    updateRequiredInfoDisplay() {
        console.log('=== requiredInfoModal updateRequiredInfoDisplay ===');
        console.log('Required info to display:', this.requiredInfo);
        console.log('Required info length:', this.requiredInfo ? this.requiredInfo.length : 0);
        console.log('Required info type:', typeof this.requiredInfo);
        
        if (this.requiredInfo) {
            const outputElement = this.template.querySelector('.slds-rich-text-editor__output');
            console.log('Output element found:', !!outputElement);
            console.log('Output element:', outputElement);
            
            if (outputElement) {
                console.log('Setting innerHTML with:', this.requiredInfo);
                outputElement.innerHTML = this.requiredInfo;
                console.log('HTML content set successfully');
                console.log('Element innerHTML after setting:', outputElement.innerHTML);
            } else {
                console.log('ERROR: Output element not found!');
                // Try alternative selector
                const altElement = this.template.querySelector('[data-field="requiredInfo"]');
                console.log('Alternative element found:', !!altElement);
            }
        } else {
            console.log('No required info to display');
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
        console.log('=== handleSubmit Debug Logs ===');
        console.log('User Response:', this.userResponse);
        console.log('User Response (trimmed):', this.userResponse?.trim());
        console.log('Is Response Empty:', !this.userResponse || this.userResponse.trim() === '');
        
        if (!this.userResponse || this.userResponse.trim() === '') {
            console.log('Validation failed - empty response');
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Validation Error',
                    message: 'Please provide a response before submitting.',
                    variant: 'warning'
                })
            );
            return;
        }

        console.log('Validation passed - proceeding with submission');
        console.log('Computed Record ID:', this.computedRecordId);
        console.log('Policy ID:', this.policyId);
        console.log('Required Info:', this.requiredInfo);
        console.log('Has Error:', this.hasError);
        console.log('Error Message:', this.errorMessage);

        // Dispatch custom event with the user's response
        const submitEvent = new CustomEvent('submitrequiredinfo', {
            detail: {
                recordId: this.computedRecordId, // This is the submission ID
                policyId: this.policyId, // This is the policy ID
                response: this.userResponse.trim()
            }
        });
        
        console.log('Dispatching submitrequiredinfo event with detail:', submitEvent.detail);
        this.dispatchEvent(submitEvent);
        
        console.log('Event dispatched successfully');
        
        // Show success toast
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Success',
                message: 'Response submitted successfully.',
                variant: 'success'
            })
        );
        
        console.log('Success toast dispatched');
        console.log('=== End handleSubmit Debug Logs ===');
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
        console.log('=== requiredInfoModal showModal getter ===');
        console.log('isOpen:', this.isOpen);
        console.log('showModal returning:', this.isOpen);
        return this.isOpen;
    }
} 