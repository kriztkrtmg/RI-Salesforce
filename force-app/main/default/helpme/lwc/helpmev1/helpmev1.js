import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { EnclosingUtilityId, minimize } from 'lightning/platformUtilityBarApi';
import USER_ID from '@salesforce/user/Id';
import FORM_FACTOR from '@salesforce/client/formFactor';
import { parseBrowser, detectOSFromUA, getDeviceType } from './browserUtils';

export default class Helpmev1 extends NavigationMixin(LightningElement) {
    @api recordId;
    objectApiName = 'HelpMe__c';
    isSubmitting = false;
    showConsentModal = false;
    isCapturingScreenshot = false;
    isSubmittingWithScreenshot = false; // Track if we're in screenshot submission flow
    
    // Metadata (hidden from form but saved to record)
    pageUrl = '';
    contextObjectLabel = '';
    browserInfoObject = null;
    screenshotData = null;
    
    @wire(EnclosingUtilityId) utilityId;
    
    @wire(CurrentPageReference)
    wiredPageRef({ data, error }) {
        if (error) {
            console.error('Error getting page reference:', error);
            return;
        }
        if (data && this.pageRef !== data) {
            this.pageRef = data;
            this.captureMetadata?.();
        }
    }

    /**
     * Getter to determine if consent modal should be shown
     */
    get shouldShowConsentModal() {
        return this.showConsentModal && !this.isCapturingScreenshot && !this.isSubmittingWithScreenshot;
    }

    /**
     * Getter for form container class
     */
    get formContainerClass() {
        return this.isCapturingScreenshot 
            ? 'slds-p-around_medium hide-component' 
            : 'slds-p-around_medium';
    }

    connectedCallback() {
        // Capture metadata immediately when component loads
        // Will also be called when pageRef wire updates
        this.captureMetadata();
    }

    /**
     * Capture all required metadata (hidden from form but saved to record)
     */
    captureMetadata() {
        // 1. Capture current page URL
        this.pageUrl = window.location.href;

        // 2. Extract object label from URL ONLY if it ends with /view (no query params)
        this.contextObjectLabel = this.extractObjectLabelFromUrl();

        // 3. Build browser info object (browser name, version, OS, device type, screen resolution)
        this.browserInfoObject = this.buildBrowserInfo();
    }

    /**
     * Add common metadata fields to the fields object
     * @param {object} fields - Fields object to add metadata to
     */
    addMetadataFields(fields) {
        fields.Requestor__c = USER_ID;
        fields.Status__c = 'New';
        fields.Page_URL__c = this.pageUrl;
        fields.Context_Object__c = this.contextObjectLabel;
        const browserInfo = this.browserInfoObject || this.buildBrowserInfo();
        fields.Browser_Info__c = this.formatBrowserInfoAsText(browserInfo);
    }

    /**
     * Format browser info object as plain text
     * @param {object} browserInfo - Browser info object
     * @returns {string} - Formatted plain text string
     */
    formatBrowserInfoAsText(browserInfo) {
        return `Browser Name: ${browserInfo.browser}\n` +
               `Browser Version: ${browserInfo.browserVersion}\n` +
               `OS: ${browserInfo.os}\n` +
               `Device Type: ${browserInfo.deviceType}\n` +
               `Screen Resolution: ${browserInfo.screenResolution}`;
    }

    buildBrowserInfo() {
        const ua = navigator.userAgent;
        const browserInfo = parseBrowser(ua);
        const os = detectOSFromUA(ua);
        const deviceType = getDeviceType(FORM_FACTOR, window.screen?.width || window.innerWidth || 0);
        const screenResolution = `${window.screen?.width || 0} × ${window.screen?.height || 0}`;
        return {
            browser: browserInfo.browser,
            browserVersion: browserInfo.version,
            os,
            deviceType,
            screenResolution,
        };
    }

    /**
 * Extract object label from URL using regex
 * ONLY extracts if URL ends with /view (no query parameters)
 * Formats the API name to a readable label
 * Pattern: /lightning/r/ObjectName/RecordId/view
 * Example: /lightning/r/VRNA__Policy__c/a0WOv000005j5WvMAI/view
 * @returns {string|null} - Object label or null if URL doesn't end with /view
 */
    extractObjectLabelFromUrl() {
        try {
            const { pathname } = new URL(window.location.href);
    
            // Must end with /view or /view/
            if (!/\/view\/?$/.test(pathname)) {
                return null;
            }
    
            // Extract object API name
            const objectApiName = pathname.match(/\/lightning\/r\/([^/]+)\/[^/]+\/view\/?$/)?.[1];
            if (!objectApiName) return null;
    
            // Convert API name to human-friendly label
            return objectApiName
                .replace(/^[A-Z0-9_]+__/, '') // remove namespace
                .replace(/__c$/, '')         // remove __c
                .replace(/_/g, ' ');        // underscores → spaces
        } catch (error) {
            console.error('Error extracting object label from URL:', error);
            return null;
        }
    }
    get screenshotComponent() {
        // Tag for bundle folder "ri_screenCapture" is <c-ri_screen-capture>
        return this.template.querySelector('c-ri_screen-capture');
    }

    createScreenshotHtml(base64Image) {
        const component = this.screenshotComponent;
        if (!component) {
            console.error('Screenshot component not found');
            return '';
        }
        return component.createScreenshotHtml(base64Image);
    }

    /**
     * Handle Save button click - show consent modal
     */
    handleSaveClick(event) {
        // Prevent any form submission
        if (event) {
            event.preventDefault();
            event.stopPropagation();
        }
        
        // Don't show modal if we're already submitting or capturing screenshot
        if (this.isSubmitting || this.isCapturingScreenshot || this.isSubmittingWithScreenshot) {
            return;
        }
        
        // Validate form first
        const allFields = this.template.querySelectorAll('lightning-input-field');
        let isValid = true;
        allFields.forEach(field => {
            if (field.required && !field.value) {
                isValid = false;
            }
        });
        
        if (!isValid) {
            this.showToast({
                title: 'Validation Error',
                message: 'Please fill in all required fields',
                variant: 'error'
            });
            return;
        }
        
        // Show consent modal
        this.showConsentModal = true;
    }

    /**
     * Handle OK button in consent modal - proceed with screenshot capture
     */
    handleConsentOk() {
        // Close modal and proceed with screenshot capture
        this.showConsentModal = false;
        this.handleSubmitWithScreenshot();
    }

    /**
     * Handle form submit (like Aura handleSubmit)
     * This should NOT be triggered directly - only from modal buttons
     */
    handleSubmit(event) {
        // If we're submitting with screenshot or without screenshot (programmatically),
        // allow the form to submit normally
        if (this.isSubmittingWithScreenshot || this.isSubmitting) {
            // Allow form submission to proceed
            return;
        }
        
        // Otherwise, prevent default form submission (user clicked submit button directly)
        event.preventDefault();
        event.stopPropagation();
        
        // This handler should only be called programmatically after modal interaction
        // If somehow triggered directly, show modal
        if (!this.showConsentModal) {
            this.showConsentModal = true;
        }
    }

    /**
     * Unified form submission handler
     * @param {object} options - Submission options
     * @param {boolean} options.withScreenshot - Whether to capture screenshot
     * @param {boolean} options.validate - Whether to validate form before submission
     * @param {boolean} options.closeModal - Whether to close consent modal
     */
    async submitForm(options = {}) {
        const { 
            withScreenshot = false, 
            validate = true, 
            closeModal = false 
        } = options;

        // Get form and fields
        const form = this.template.querySelector('lightning-record-edit-form');
        if (!form) {
            this.showToast({
                title: 'Error',
                message: 'Form not found. Please try again.',
                variant: 'error'
            });
            return;
        }

        const allFields = this.template.querySelectorAll('lightning-input-field');

        // Validate if required
        if (validate) {
            let isValid = true;
            allFields.forEach(field => {
                if (field.required && !field.value) {
                    isValid = false;
                }
            });

            if (!isValid) {
                this.showToast({
                    title: 'Validation Error',
                    message: 'Please fill in all required fields',
                    variant: 'error'
                });
                return;
            }
        }

        // Set submission flags
        this.isSubmitting = true;
        if (withScreenshot) {
            this.isSubmittingWithScreenshot = true;
        }

        // Re-capture metadata
        this.captureMetadata();

        // Close modal if needed
        if (closeModal) {
            this.showConsentModal = false;
        }

        // Collect form fields
        const fields = {};
        allFields.forEach(field => {
            if (field.value !== undefined && field.value !== null && field.fieldName) {
                fields[field.fieldName] = field.value;
            }
        });

        // Add metadata
        this.addMetadataFields(fields);

        // Handle screenshot
        if (withScreenshot) {
            try {
                this.showConsentModal = false;
                this.isCapturingScreenshot = true;

                await this.handleMinimize();
                await new Promise(resolve => setTimeout(resolve, 500));

                const screenshot = await this.captureScreenshot();
                this.screenshotData = screenshot;

                const screenshotHtml = this.createScreenshotHtml(screenshot);
                fields.Screenshot__c = screenshotHtml;

                await new Promise(resolve => setTimeout(resolve, 100));
                form.submit(fields);

            } catch (error) {
                console.error('Error capturing screenshot:', error);
                this.isCapturingScreenshot = false;
                this.isSubmittingWithScreenshot = false;
                this.isSubmitting = false;

                if (error.message && error.message.includes('cancelled')) {
                    this.showConsentModal = true;
                    this.showToast({
                        title: 'Screenshot Cancelled',
                        message: 'Screenshot was cancelled. Please try again or submit without screenshot.',
                        variant: 'info'
                    });
                    return;
                }

                this.showToast({
                    title: 'Screenshot Failed',
                    message: 'Submitting without screenshot. ' + (error.body?.message || error.message),
                    variant: 'warning'
                });
                // Retry without screenshot
                await this.submitForm({ withScreenshot: false, validate: false, closeModal: true });
            }
        } else {
            // Add existing screenshot if available
            if (this.screenshotData) {
                fields.Screenshot__c = this.createScreenshotHtml(this.screenshotData);
            }

            form.submit(fields);
        }
    }

    /**
     * Handle Submit with Screenshot
     */
    async handleSubmitWithScreenshot() {await this.submitForm({ withScreenshot: true,  validate: true, closeModal: false });}

    /**
     * Handle Submit without Screenshot (direct from main form, bypasses modal)
     */
    handleSubmitWithoutScreenshotDirect() {this.submitForm({ withScreenshot: false, validate: true, closeModal: false });}

    /**
     * Handle Submit without Screenshot (from consent modal)
     */
    handleSubmitWithoutScreenshot() {this.submitForm({ withScreenshot: false, validate: true, closeModal: true });}

    async captureScreenshot() {
        const component = await this.waitForScreenCaptureComponent();
        if (!component) {
            throw new Error('Screen capture component not available');
        }
        return await component.captureScreenshot();
    }

    async waitForScreenCaptureComponent(maxAttempts = 10, interval = 100) {
        for (let i = 0; i < maxAttempts; i++) {
            if (this.screenshotComponent) return this.screenshotComponent;
            await new Promise(r => setTimeout(r, interval));
        }
        // Return whatever is available (may be undefined)
        return this.screenshotComponent;
    }
    
    async handleSuccess(event) {
        // Reset submission flags
        this.isSubmitting = false;
        this.isCapturingScreenshot = false;
        this.isSubmittingWithScreenshot = false;
    
        const recordId = event?.detail?.id;
        const recordName = event?.detail?.fields?.Name?.value || '';
    
        // Reset input fields
        this.recordId = null;
        this.template.querySelectorAll('lightning-input-field').forEach(field => field?.reset?.());
    
        this.showToast({
            title: 'Success',
            message: `Your request has been saved successfully with the ticket ${recordName || recordId}`,
            variant: 'success',
            mode: 'dismissable',
            duration: 3000
        });
    
        // Navigate to the created record
        if (recordId) {
            this.navigateToRecord(recordId);
        }
    
        // Minimize utility bar
        this.handleMinimize();
    
        // Reset component state
        this.showConsentModal = false;
        this.screenshotData = null;
    
        // Re-capture metadata for next submission
        this.captureMetadata();
    }

    handleError(event) {
        // Reset component flags
        this.isSubmitting = false;
        this.isCapturingScreenshot = false;
        this.isSubmittingWithScreenshot = false;
    
        // Extract and log errors safely
        const errors = event?.detail || event;
        console.error('Error creating HelpMe record:', errors);
    
        // Close consent modal if open
        this.showConsentModal = false;
    
        // Clear screenshot state
        this.screenshotData = null;
    
        // Show toast
        this.showToast({
            title: 'Failure!',
            message: 'Your request could not be submitted due to a system error. Please try again later.',
            variant: 'error',
            mode: 'dismissable'
        });
    }

    navigateToRecord(recordId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'HelpMe__c',
                actionName: 'view'
            }
        });
    }

    async handleMinimize() {
        try {
            // Wait for utilityId to be available (up to 500ms)
            for (let i = 0; i < 10 && !this.utilityId; i++) {
                await new Promise(r => setTimeout(r, 50));
            }
    
            // Handle both wire result formats: direct value or {data, error}
            const utilityIdValue = this.utilityId?.data ?? this.utilityId;
    
            if (!utilityIdValue) {
                console.warn('Utility ID not available for minimization');
                return;
            }
    
            await minimize(utilityIdValue);
        } catch (error) {
            console.error('Error minimizing the Utility:', error);
        }
    }

    resetForm() {
        // Reset component state
        this.recordId = null;
        this.screenshotData = null;
        this.isSubmitting = false;
        this.showConsentModal = false;
    
        // Reset all lightning-input-field components (LDS controls)
        this.template.querySelectorAll('lightning-input-field').forEach(field => field?.reset?.());
    
        // Reset lightning-record-edit-form (full form reset)
        const editForm = this.template.querySelector('lightning-record-edit-form');
        editForm?.reset?.();
  
        // Capture metadata again
        this.captureMetadata();
    }

    showToast({ title, message, variant = 'info', mode, duration }) {
        this.dispatchEvent(new ShowToastEvent({
            title: title || 'Notification',
            message,
            variant,
            ...(mode && { mode }),
            ...(duration && { duration })
        }));
    }
}