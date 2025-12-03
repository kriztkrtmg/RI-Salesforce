import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import { EnclosingUtilityId, minimize } from 'lightning/platformUtilityBarApi';
import { CurrentPageReference } from 'lightning/navigation';
import USER_ID from '@salesforce/user/Id';
import attachScreenshotToRecord from '@salesforce/apex/RI_HelpMeController.attachScreenshotToRecord';

export default class Helpmev1 extends NavigationMixin(LightningElement) {
    @api recordId;
    objectApiName = 'HelpMe__c';
    isSubmitting = false;
    showConsentModal = false;
    isCapturingScreenshot = false;
    isSubmittingWithScreenshot = false; // Track if we're in screenshot submission flow
    
    // Metadata (hidden from form but saved to record)
    pageUrl = '';
    contextRecordId = null;
    browserInfo = '';
    screenshotData = null;
    
    @wire(EnclosingUtilityId) utilityId;
    
    @wire(CurrentPageReference)
    wiredPageRef({ data, error }) {
        if (data) {
            this.pageRef = data;
            // Re-capture metadata when page reference is available
            this.captureMetadata();
        }
        if (error) {
            console.error('Error getting page reference:', error);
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
        
        // 2. Capture context record ID from page reference
        this.contextRecordId = 
            this.recordId || 
            this.pageRef?.state?.recordId || 
            this.pageRef?.state?.c__recordId ||
            this.extractRecordIdFromUrl() ||
            null;
        
        // 3. Capture browser and device information
        this.browserInfo = this.getBrowserAndDeviceInfo();
        
        // 4. Log user agent
        console.log('User Agent:', navigator.userAgent);
        console.log('Browser Info:', this.browserInfo);
    }

    /**
     * Extract record ID from URL if not available from page reference
     */
    extractRecordIdFromUrl() {
        try {
            const url = window.location.href;
            
            // Pattern 1: Lightning record page - /lightning/r/ObjectName/RecordId/view
            const lightningRecordMatch = url.match(/\/lightning\/r\/[^\/]+\/([a-zA-Z0-9]{15,18})(?:\/|$|\?)/);
            if (lightningRecordMatch && lightningRecordMatch[1]) {
                const potentialId = lightningRecordMatch[1];
                if (potentialId.length === 15 || potentialId.length === 18) {
                    console.log('Extracted record ID from Lightning URL:', potentialId);
                    return potentialId;
                }
            }
            
            // Pattern 2: Classic record page - /RecordId or /RecordId?...
            const classicRecordMatch = url.match(/\/([a-zA-Z0-9]{15,18})(?:\/|\?|$)/);
            if (classicRecordMatch && classicRecordMatch[1]) {
                const potentialId = classicRecordMatch[1];
                // Validate it's not part of the domain or other path segments
                const urlObj = new URL(url);
                const pathParts = urlObj.pathname.split('/').filter(p => p);
                if (pathParts.length > 0) {
                    const lastPart = pathParts[pathParts.length - 1];
                    if (lastPart.length === 15 || lastPart.length === 18) {
                        console.log('Extracted record ID from Classic URL:', lastPart);
                        return lastPart;
                    }
                }
            }
            
            // Pattern 3: Generic pattern - any 15-18 char ID in URL path
            const genericMatch = url.match(/[\/]([a-zA-Z0-9]{15,18})([\/\?]|$)/);
            if (genericMatch && genericMatch[1]) {
                const potentialId = genericMatch[1];
                if (potentialId.length === 15 || potentialId.length === 18) {
                    console.log('Extracted record ID from generic pattern:', potentialId);
                    return potentialId;
                }
            }
        } catch (error) {
            console.warn('Error extracting record ID from URL:', error);
        }
        return null;
    }

    /**
     * Get comprehensive browser and device information
     */
    getBrowserAndDeviceInfo() {
        const info = {
            browser: this.getBrowserName(),
            browserVersion: this.getBrowserVersion(),
            os: this.getOS(),
            deviceType: this.getDeviceType(),
            screenResolution: `${window.screen.width} × ${window.screen.height}`,
            userAgent: navigator.userAgent,
            timestamp: new Date().toISOString()
        };
        
        return JSON.stringify(info, null, 2);
    }

    /**
     * Detect browser name
     */
    getBrowserName() {
        const userAgent = navigator.userAgent;
        if (userAgent.indexOf('Chrome') > -1 && userAgent.indexOf('Edg') === -1) return 'Chrome';
        if (userAgent.indexOf('Safari') > -1 && userAgent.indexOf('Chrome') === -1) return 'Safari';
        if (userAgent.indexOf('Firefox') > -1) return 'Firefox';
        if (userAgent.indexOf('Edg') > -1) return 'Edge';
        if (userAgent.indexOf('MSIE') > -1 || userAgent.indexOf('Trident') > -1) return 'Internet Explorer';
        return 'Unknown';
    }

    /**
     * Detect browser version
     */
    getBrowserVersion() {
        const userAgent = navigator.userAgent;
        const match = userAgent.match(/(Chrome|Safari|Firefox|Edg|Version)\/(\d+)/);
        console.log('UserAgent:', userAgent);
        return match ? match[2] : 'Unknown';
    }

    /**
     * Detect operating system
     */
    getOS() {
        const userAgent = navigator.userAgent;
        if (userAgent.indexOf('Win') > -1) return 'Windows';
        if (userAgent.indexOf('Mac') > -1) return 'macOS';
        if (userAgent.indexOf('Linux') > -1) return 'Linux';
        if (userAgent.indexOf('Android') > -1) return 'Android';
        if (userAgent.indexOf('iOS') > -1 || /iPad|iPhone|iPod/.test(userAgent)) return 'iOS';
        return 'Unknown';
    }

    /**
     * Detect device type
     */
    getDeviceType() {
        const width = window.screen.width;
        const height = window.screen.height;
        const userAgent = navigator.userAgent;
        
        if (/iPad|Android|Mobile|iPhone|iPod/.test(userAgent)) {
            if (width >= 768) return 'Tablet';
            return 'Mobile';
        }
        return 'Desktop';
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
     * Handle Submit with Screenshot
     */
    async handleSubmitWithScreenshot() {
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
        
        // Disable buttons while capturing
        this.isSubmitting = true;
        this.isSubmittingWithScreenshot = true; // Mark that we're submitting with screenshot
        
        // IMPORTANT: Collect form data BEFORE hiding the form
        const form = this.template.querySelector('lightning-record-edit-form');
        if (!form) {
            this.isSubmitting = false;
            this.isSubmittingWithScreenshot = false;
            this.showToast({
                title: 'Error',
                message: 'Form not found. Please try again.',
                variant: 'error'
            });
            return;
        }
        
        // Re-capture metadata right before submission to ensure we have latest values
        this.captureMetadata();
        
        // Get fields from form BEFORE hiding (reuse allFields from validation above)
        const fields = {};
        allFields.forEach(field => {
            if (field.value !== undefined && field.value !== null && field.fieldName) {
                fields[field.fieldName] = field.value;
            }
        });
        
        // Add metadata (hidden from form but saved to record)
        fields.Requestor__c = USER_ID;
        fields.Status__c = 'New';
        fields.Page_URL__c = this.pageUrl;
        fields.Context_Record_Id__c = this.contextRecordId;
        fields.Browser_Info__c = this.browserInfo;
        
        try {
            // Hide modal and component before capturing screenshot
            this.showConsentModal = false;
            this.isCapturingScreenshot = true;
            
            // Minimize utility bar before taking screenshot
            await this.handleMinimize();
            
            // Wait a moment for UI to update (modal close, component hide, utility bar minimize)
            await new Promise(resolve => setTimeout(resolve, 300));
            
            // Capture screenshot (browser will show permission dialog)
            const screenshot = await this.captureScreenshot();
            this.screenshotData = screenshot;
            
            // Now submit the form - form might be hidden but we have the reference and data
            // Use setTimeout to ensure DOM has updated
            await new Promise(resolve => setTimeout(resolve, 100));
            form.submit(fields);
            
        } catch (error) {
            console.error('Error capturing screenshot:', error);
            // Show component again if screenshot fails
            this.isCapturingScreenshot = false;
            this.isSubmittingWithScreenshot = false;
            // Re-enable buttons if screenshot fails
            this.isSubmitting = false;
            
            // Check if user cancelled the screenshot
            if (error.message && error.message.includes('cancelled')) {
                // User cancelled - show modal again and don't submit
                this.isCapturingScreenshot = false;
                this.isSubmittingWithScreenshot = false;
                this.showConsentModal = true;
                this.isSubmitting = false;
                this.showToast({
                    title: 'Screenshot Cancelled',
                    message: 'Screenshot was cancelled. Please try again or submit without screenshot.',
                    variant: 'info'
                });
                return;
            }
            
            // Fallback to submit without screenshot
            this.showToast({
                title: 'Screenshot Failed',
                message: 'Submitting without screenshot. ' + (error.body?.message || error.message),
                variant: 'warning'
            });
            // Submit without screenshot
            this.handleSubmitWithoutScreenshot();
        }
    }

    /**
     * Handle Submit without Screenshot (direct from main form, bypasses modal)
     */
    handleSubmitWithoutScreenshotDirect() {
        // Re-capture metadata right before submission to ensure we have latest values
        this.captureMetadata();
        
        // Trigger form submit directly
        const form = this.template.querySelector('lightning-record-edit-form');
        if (form) {
            // Get fields from form
            const fields = {};
            const allFields = this.template.querySelectorAll('lightning-input-field');
            allFields.forEach(field => {
                if (field.value !== undefined && field.value !== null && field.fieldName) {
                    fields[field.fieldName] = field.value;
                }
            });
            
            // Add metadata (hidden from form but saved to record)
            fields.Requestor__c = USER_ID;
            fields.Status__c = 'New';
            fields.Page_URL__c = this.pageUrl;
            fields.Context_Record_Id__c = this.contextRecordId;
            fields.Browser_Info__c = this.browserInfo;
            
            this.isSubmitting = true;
            form.submit(fields);
        }
    }

    /**
     * Handle Submit without Screenshot (from consent modal)
     */
    handleSubmitWithoutScreenshot() {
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
        
        // Re-capture metadata right before submission to ensure we have latest values
        this.captureMetadata();
        
        // Close modal immediately
        this.showConsentModal = false;
        
        // Trigger form submit
        const form = this.template.querySelector('lightning-record-edit-form');
        if (form) {
            // Get fields from form
            const fields = {};
            allFields.forEach(field => {
                if (field.value !== undefined && field.value !== null && field.fieldName) {
                    fields[field.fieldName] = field.value;
                }
            });
            
            // Add metadata (hidden from form but saved to record)
            fields.Requestor__c = USER_ID;
            fields.Status__c = 'New';
            fields.Page_URL__c = this.pageUrl;
            fields.Context_Record_Id__c = this.contextRecordId;
            fields.Browser_Info__c = this.browserInfo;
            fields.Screenshot__c = this.screenshotData;
            
            this.isSubmitting = true;
            form.submit(fields);
        }
    }

    /**
     * Capture screenshot using native browser
     */
    async captureScreenshot() {
        try {
            // Use native screen capture API only
            if (navigator.mediaDevices && navigator.mediaDevices.getDisplayMedia) {
                return await this.captureScreenNative();
            } else {
                throw new Error('Native screen capture API is not supported in this browser');
            }
        } catch (error) {
            console.error('Screenshot capture error:', error);
            throw new Error('Unable to take screenshot: ' + error.message);
        }
    }

    /**
     * Capture screenshot using native getDisplayMedia API
     */
    async captureScreenNative() {
        try {
            // Request screen capture permission
            const stream = await navigator.mediaDevices.getDisplayMedia({
                video: {
                    width: window.screen.width,
                    height: window.screen.height
                }
            });
    
            const track = stream.getVideoTracks()[0];
    
            // Check if ImageCapture is supported
            if (!('ImageCapture' in window)) {
                track.stop();
                stream.getTracks().forEach(t => t.stop());
                throw new Error('ImageCapture API is not supported in this browser');
            }
    
            // Capture screenshot using ImageCapture
            const imageCapture = new ImageCapture(track);
            const bitmap = await imageCapture.grabFrame();
    
            // Convert bitmap to canvas
            const canvas = document.createElement('canvas');
            canvas.width = bitmap.width;
            canvas.height = bitmap.height;
            canvas.getContext('2d').drawImage(bitmap, 0, 0);
    
            // Stop all tracks to release resources
            stream.getTracks().forEach(t => t.stop());
    
            // Convert to base64 (remove data:image/png;base64, prefix)
            return canvas.toDataURL('image/png').split(',')[1];
    
        } catch (error) {
            // If user cancels the permission prompt, throw a specific error
            if (error.name === 'NotAllowedError' || error.name === 'AbortError') {
                throw new Error('Screen capture was cancelled by user');
            }
            throw error;
        }
    }


    async handleSuccess(event) {
        // Reset submission flags
        this.isSubmitting = false;
        this.isCapturingScreenshot = false;
        this.isSubmittingWithScreenshot = false;
    
        const recordId = event?.detail?.id;
        const recordName = event?.detail?.fields?.Name?.value || '';
    
        // Attach screenshot if available
        if (this.screenshotData && recordId) {
            try {
                await attachScreenshotToRecord({
                    recordId,
                    base64Image: this.screenshotData,
                    fileName: `HelpMe_Screenshot_${Date.now()}.png`
                });
            } catch (error) {
                console.error('Error attaching screenshot:', error);

            }
        }
    
        // Reset input fields
        this.recordId = null;
        this.template.querySelectorAll('lightning-input-field')
            .forEach(field => field?.reset?.());
    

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
        this.template.querySelectorAll('lightning-input-field')
            .forEach(field => field?.reset?.());
    
        // Reset lightning-record-edit-form (full form reset)
        const editForm = this.template.querySelector('lightning-record-edit-form');
        editForm?.reset?.();
    
        // Reset any native <form> element inside (if present)
        editForm?.template?.querySelector('form')?.reset?.();
    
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