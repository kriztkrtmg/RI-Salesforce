import { LightningElement, api, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { EnclosingUtilityId, minimize } from 'lightning/platformUtilityBarApi';
import USER_ID from '@salesforce/user/Id';
import FORM_FACTOR from '@salesforce/client/formFactor';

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

        // 2. Extract object label from URL ONLY if it ends with /view (no query params)
        this.contextObjectLabel = this.extractObjectLabelFromUrl();
    
        // 3. Capture browser and device information
        this.browserInfo = this.getBrowserAndDeviceInfo();
        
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
        
        // Get browser info as object and format as plain text
        const browserInfo = this.getBrowserAndDeviceInfoObject();
        fields.Browser_Info__c = this.formatBrowserInfoAsText(browserInfo);
    }

    /**
     * Get comprehensive browser and device information as object (not JSON string)
     * @returns {object} - Object containing browser and device information
     */
    getBrowserAndDeviceInfoObject() {
        const ua = navigator.userAgent;
        const browserInfo = this.getBrowserInfoFromUA(ua);
        const os = this.getOSFromUA(ua);
        const deviceType = this.getDeviceType();
        const screenResolution = `${window.screen?.width || 0} × ${window.screen?.height || 0}`;
        
        return {
            browser: browserInfo.browser,
            browserVersion: browserInfo.version,
            os: os,
            deviceType: deviceType,
            screenResolution: screenResolution
        };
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
    /**
     * Get comprehensive browser and device information
     * Captures userAgent once and extracts all information in a single pass
     * @returns {string} - JSON string of browser and device information
     */
    getBrowserAndDeviceInfo() {
        // Capture userAgent once
        const ua = navigator.userAgent;
        
        // Extract browser info
        const browserInfo = this.getBrowserInfoFromUA(ua);
        
        // Extract OS info
        const os = this.getOSFromUA(ua);
        
        // Get device type (uses FORM_FACTOR, not userAgent)
        const deviceType = this.getDeviceType();
        
        // Get screen resolution
        const screenResolution = `${window.screen?.width || 0} × ${window.screen?.height || 0}`;
        
        const info = {
            browser: browserInfo.browser,
            browserVersion: browserInfo.version,
            os: os,
            deviceType: deviceType,
            screenResolution: screenResolution,
            userAgent: ua,
            timestamp: new Date().toISOString()
        };
        
        return JSON.stringify(info, null, 2);
    }

    /**
     * Get browser name and version from user agent string
     * @param {string} ua - User agent string
     * @returns {{browser: string, version: string}} - Browser info object
     */
    getBrowserInfoFromUA(ua) {
        let browser = "Unknown";
        let version = "Unknown";

        // Edge (Chromium) - must check first since it contains "Chrome"
        if (ua.includes("Edg/")) {
            browser = "Edge";
            version = ua.match(/Edg\/(\d+)/)?.[1] || "Unknown";
            return { browser, version };
        }

        // Opera
        if (ua.includes("OPR/")) {
            browser = "Opera";
            version = ua.match(/OPR\/(\d+)/)?.[1] || "Unknown";
            return { browser, version };
        }

        // Chrome (not Edge or Opera)
        if (ua.includes("Chrome/") && !ua.includes("Edg/") && !ua.includes("OPR/")) {
            browser = "Chrome";
            version = ua.match(/Chrome\/(\d+)/)?.[1] || "Unknown";
            return { browser, version };
        }

        // Firefox
        if (ua.includes("Firefox/")) {
            browser = "Firefox";
            version = ua.match(/Firefox\/(\d+)/)?.[1] || "Unknown";
            return { browser, version };
        }

        // Safari (Safari version comes from "Version/")
        if (ua.includes("Safari/") && !ua.includes("Chrome")) {
            browser = "Safari";
            version = ua.match(/Version\/(\d+)/)?.[1] || "Unknown";
            return { browser, version };
        }

        // Internet Explorer
        if (ua.includes("MSIE ")) {
            browser = "Internet Explorer";
            version = ua.match(/MSIE (\d+)/)?.[1] || "Unknown";
            return { browser, version };
        }

        if (ua.includes("Trident/")) {
            browser = "Internet Explorer";
            version = ua.match(/rv:(\d+)/)?.[1] || "Unknown";
            return { browser, version };
        }

        return { browser, version };
    }

    /**
     * Get OS from user agent string
     * @param {string} ua - User agent string
     * @returns {string} - Operating system name
     */
    getOSFromUA(ua) {
        if (ua.includes('Win')) return 'Windows';
        if (ua.includes('Mac') && !ua.includes('iPhone') && !ua.includes('iPad')) return 'macOS';
        if (ua.includes('Linux') && !ua.includes('Android')) return 'Linux';
        if (ua.includes('Android')) return 'Android';
        if (/iPad|iPhone|iPod/.test(ua)) return 'iOS';
        if (ua.includes('CrOS')) return 'Chrome OS';
        return 'Unknown';
    }

    /**
     * Detect browser name (backward compatibility)
     * @returns {string} - Browser name
     */
    getBrowserName() {
        return this.getBrowserInfoFromUA(navigator.userAgent).browser;
    }

    /**
     * Detect browser version (backward compatibility)
     * @returns {string} - Browser version
     */
    getBrowserVersion() {
        return this.getBrowserInfoFromUA(navigator.userAgent).version;
    }

    /**
     * Detect operating system (backward compatibility)
     * @returns {string} - Operating system name
     */
    getOS() {
        return this.getOSFromUA(navigator.userAgent);
    }

    getDeviceType() {
        switch (FORM_FACTOR?.toLowerCase()) {
            case 'large':
                return 'Desktop';
            case 'medium':
                return 'Tablet';
            case 'small':
                return 'Mobile';
            default: {
                // Fallback to screen width if FORM_FACTOR is unavailable
                const width = window.screen?.width || window.innerWidth;
                if (width >= 1024) return 'Desktop';
                if (width >= 768) return 'Tablet';
                return 'Mobile';
            }
        }
    }

    createScreenshotHtml(base64Image) {
        if (!base64Image) {
            return '';
        }
        
        // Ensure base64 string doesn't have data URI prefix
        let cleanBase64 = base64Image;
        if (base64Image.startsWith('data:image')) {
            cleanBase64 = base64Image.substring(base64Image.indexOf(',') + 1);
        }
        
        // Create HTML with embedded base64 image
        return '<img src="data:image/png;base64,' + cleanBase64 + '" ' +
               'alt="HelpMe Screenshot" ' +
               'style="max-width: 100%; height: auto; border: 1px solid #ddd; border-radius: 4px;"/>';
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
    async handleSubmitWithScreenshot() {
        await this.submitForm({ 
            withScreenshot: true, 
            validate: true, 
            closeModal: false 
        });
    }

    /**
     * Handle Submit without Screenshot (direct from main form, bypasses modal)
     */
    handleSubmitWithoutScreenshotDirect() {
        this.submitForm({ 
            withScreenshot: false, 
            validate: false, 
            closeModal: false 
        });
    }

    /**
     * Handle Submit without Screenshot (from consent modal)
     */
    handleSubmitWithoutScreenshot() {
        this.submitForm({ 
            withScreenshot: false, 
            validate: true, 
            closeModal: true 
        });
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
     * Includes Safari fallback using video element
     */
    async captureScreenNative() {
        try {       
            // Request screen capture permission
            const stream = await navigator.mediaDevices.getDisplayMedia({
                video: {
                    // Request current window dimensions for better quality
                    width: { ideal: window.innerWidth, max: window.screen.width },
                    height: { ideal: window.innerHeight, max: window.screen.height },
                    frameRate: { ideal: 30, max: 30 }
                },
                audio: false, // We don't need audio
                preferCurrentTab: true // Hint to prefer current tab (Chrome/Edge support)
            });
    
            const track = stream.getVideoTracks()[0];
    
            // Check if ImageCapture and grabFrame are supported (Safari doesn't support grabFrame)
            const hasImageCapture = 'ImageCapture' in window;
            const hasGrabFrame = hasImageCapture && ImageCapture.prototype.grabFrame;
    
            let canvas;
    
            if (hasGrabFrame) {
                // Use ImageCapture.grabFrame() for Chrome, Edge, Firefox
                try {
                    const imageCapture = new ImageCapture(track);
                    const bitmap = await imageCapture.grabFrame();
                    
                    // Convert bitmap to canvas
                    canvas = document.createElement('canvas');
                    canvas.width = bitmap.width;
                    canvas.height = bitmap.height;
                    canvas.getContext('2d').drawImage(bitmap, 0, 0);
                } catch (grabFrameError) {
                    console.warn('grabFrame() failed, falling back to video element method:', grabFrameError);
                    // Fall through to video element method
                    canvas = await this.captureFrameFromVideo(track);
                }
            } else {
                // Safari fallback: Use video element to capture frame
                canvas = await this.captureFrameFromVideo(track);
            }
    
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

    /**
     * Capture frame from video track using video element (Safari fallback)
     * @param {MediaStreamTrack} track - Video track from getDisplayMedia
     * @returns {Promise<HTMLCanvasElement>} - Canvas with captured frame
     */
    async captureFrameFromVideo(track) {
        return new Promise((resolve, reject) => {
            try {
                // Create video element
                const video = document.createElement('video');
                video.autoplay = true;
                video.playsInline = true;
                video.muted = true;
                
                // Create stream from track
                const stream = new MediaStream([track]);
                video.srcObject = stream;
                
                // Wait for video to be ready
                video.onloadedmetadata = () => {
                    // Set video dimensions
                    video.width = video.videoWidth;
                    video.height = video.videoHeight;
                    
                    // Wait a bit for video to start playing
                    video.onplaying = () => {
                        // Small delay to ensure frame is ready
                        setTimeout(() => {
                            try {
                                // Create canvas and draw video frame
                                const canvas = document.createElement('canvas');
                                canvas.width = video.videoWidth;
                                canvas.height = video.videoHeight;
                                const ctx = canvas.getContext('2d');
                                ctx.drawImage(video, 0, 0);
                                
                                // Clean up
                                video.srcObject = null;
                                stream.getTracks().forEach(t => t.stop());
                                
                                resolve(canvas);
                            } catch (error) {
                                video.srcObject = null;
                                stream.getTracks().forEach(t => t.stop());
                                reject(error);
                            }
                        }, 100);
                    };
                    
                    // Start playing
                    video.play().catch(reject);
                };
                
                video.onerror = (error) => {
                    video.srcObject = null;
                    stream.getTracks().forEach(t => t.stop());
                    reject(new Error('Video element error: ' + error.message));
                };
                
            } catch (error) {
                reject(error);
            }
        });
    }


    async handleSuccess(event) {
        // Reset submission flags
        this.isSubmitting = false;
        this.isCapturingScreenshot = false;
        this.isSubmittingWithScreenshot = false;
    
        const recordId = event?.detail?.id;
        const recordName = event?.detail?.fields?.Name?.value || '';
    
        // Screenshot is already saved in Screenshot__c field during form submission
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