import { LightningElement, track, api, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { NavigationMixin } from 'lightning/navigation';
import hasPermission from '@salesforce/customPermission/RNG_Beta_User_Visibility';
import getAccountAndPolicyForSubmission from '@salesforce/apex/RI_QuickSubmissionService.getAccountAndPolicyForSubmission';
import hasBillingRecord from '@salesforce/apex/RI_QuickSubmissionService.hasBillingRecord';

export default class Ri_Quick_Submission extends NavigationMixin(LightningElement) {
    @api recordId;
    
    // API properties to accept account and policy IDs from parent
    @api accountId;
    @api policyId;
    
    // Flag to indicate if component is inside a modal
    @api isInModal = false;
    
    // Flag to indicate read-only mode when account and policy are pre-selected
    get isReadOnlyMode() {
        return !!(this.accountId && this.policyId);
    }

    @track currentStepIndex = 0;

    @track account = null;
    @track policy = null;
    @track documents = null;
    @track selectedLOB = '';
    
    // Error message tracking for inline display
    @track errorMessage = null;
    @track errorTitle = null;
    errorTimeoutId = null; // Track timeout ID for auto-hide
    
    // Summary page message
    @track summaryMessage = 'Your submission has been successfully completed';
    @track summaryMessageType = 'success'; // 'success' or 'warning'

    // Step configuration
    get stepNames() {
        return [
            'Account & Policy Details',
            'Billing Details',
            'Manage Documents',
            'Summary'
        ];
    }
    get hasBetaPermission() {
        return true;
    }

    get totalSteps() {
        return this.stepNames.length;
    }

    get currentStepName() {
        return this.stepNames[this.currentStepIndex] || '';
    }

    get currentStepNumber() {
        return this.currentStepIndex + 1;
    }

    get stepIndicatorData() {
        return this.stepNames.map((stepName, index) => ({
            name: stepName,
            index: index,
            stepNumber: index + 1,
            isActive: index <= this.currentStepIndex,
            isCurrent: index === this.currentStepIndex,
            isCompleted: index < this.currentStepIndex,
            isLast: index === this.stepNames.length - 1
        }));
    }

    // Duplicate account tracking properties
    @track hasDuplicate = false;
    @track duplicateAccount = null;
    @track duplicatePolicies = [];

    // Preselected account properties for CAO controller
    @track preselectedAccountId = null;
    @track preselectedAccount = null;
    @track preselectedPolicyId = null;
    
    // Store policy form data for navigation persistence
    @track preservedPolicyFormData = null;

    // Track if "Use This Account" has been used to permanently hide duplicate check
    @track hasUsedExistingAccount = false;
    
    // Track if an account is currently selected in the CAO controller
    @track isAccountSelectedInCAO = false;
    
    // Store pending prefill data when form is not available yet
    @track pendingPrefillData = null;
    
    // Store document data from prefill event for VDoc upload
    @track documentData = null;

    // Track if we should auto-complete CAO step
    @track shouldAutoComplete = false;
    @track isInitializing = false;
    
    // Track if policy has billing record
    @track policyHasBilling = false;

    connectedCallback() {
        // If both accountId and policyId are provided, auto-complete the CAO step
        if (this.accountId && this.policyId) {
            this.initializeWithExistingPolicy();
        }
    }

    async initializeWithExistingPolicy() {
        if (this.isInitializing) return;
        this.isInitializing = true;
        
        try {
            // Fetch account and policy data using Apex method
            const result = await getAccountAndPolicyForSubmission({ 
                accountId: this.accountId, 
                policyId: this.policyId 
            });
            
            if (result && result.account && result.policy) {
                // Set preselected data
                this.preselectedAccountId = result.account.Id;
                this.preselectedAccount = result.account;
                this.preselectedPolicyId = result.policy.Id;
                
                // Store account and policy for later use
                this.account = result.account;
                this.policy = result.policy;
                
                // Store policy data to pass to account selection flow for pre-population
                this.preservedPolicyFormData = result.policy;
                
                // Check if policy has billing record
                await this.checkPolicyHasBilling();
                
                // Stay on Account & Policy Details step (step 0) - don't auto-advance
                // The account selection flow will show read-only account details and pre-populate policy form
                this.currentStepIndex = 0;
            }
        } catch (error) {
            console.error('Error initializing with existing policy:', error);
            // Clear any existing timeout before setting a new one
            if (this.errorTimeoutId) {
                clearTimeout(this.errorTimeoutId);
                this.errorTimeoutId = null;
            }
            
            this.errorTitle = 'Error';
            this.errorMessage = 'Failed to load policy data: ' + this.extractErrorMessage(error);
            
            // Auto-hide error after 10 seconds
            this.errorTimeoutId = setTimeout(() => {
                this.errorMessage = null;
                this.errorTitle = null;
                this.errorTimeoutId = null;
            }, 10000);
        } finally {
            this.isInitializing = false;
        }
    }

    get isStepCAO() {
        return this.currentStepIndex === 0;
    }

    get isStepBilling() {
        return this.currentStepIndex === 1;
    }

    get isStepDocuments() {
        return this.currentStepIndex === 2;
    }

    get isStepSummary() {
        return this.currentStepIndex === 3;
    }

    get hasSelectedAccount() {
        return (this.preselectedAccountId !== null && this.preselectedAccountId !== undefined) || this.isAccountSelectedInCAO;
    }

    get shouldShowDuplicateCheck() {
        // Show duplicate check when:
        // 1. There's a duplicate detected AND
        // 2. No account is currently selected in the account selection flow AND
        // 3. "Use This Account" has not been used yet
        return this.hasDuplicate && !this.hasSelectedAccount && !this.hasUsedExistingAccount;
    }

    get shouldShowUploadComponents() {
        // Only show upload components on the first step (Account & Policy Details) and when LOB is selected
        const shouldShow = this.currentStepIndex === 0 && this.selectedLOB && this.selectedLOB !== '';
        return shouldShow;
    }

    handleLOBSelected(event) {
        this.selectedLOB = event.detail;
    }

    async handleCAOComplete(event) {
        this.account = event.detail.account;
        this.policy = event.detail.policy;

        // Clear preselected account data after CAO completion
        this.preselectedAccountId = null;
        this.preselectedAccount = null;
        this.preselectedPolicyId = null;

        // Clear duplicate check data when account is selected/completed
        this.hasDuplicate = false;
        this.duplicateAccount = null;
        this.duplicatePolicies = [];
        this.hasUsedExistingAccount = false;

        // Clear preserved policy form data after successful completion
        this.preservedPolicyFormData = null;

        // Upload document to VDoc in the background if document data is available
        if (this.documentData && this.policy && this.policy.Id) {
            // Start upload in background without blocking the UI
            this.uploadDocumentToVDocInBackground();
        }

        // Check if policy has billing record
        await this.checkPolicyHasBilling();

        this.currentStepIndex = 1; // Move to Billing step
    }

    /**
     * Check if the current policy has a billing record
     */
    async checkPolicyHasBilling() {
        try {
            this.policyHasBilling = await hasBillingRecord({ policyId: this.policy.Id });
        } catch (error) {
            console.error('Error checking billing record:', error);
            this.policyHasBilling = false;
        }
    }

    async handleBillingComplete(event) {
        const billingData = event.detail || {};
        this.policy = {
            ...(this.policy ?? {}),
            ...(billingData ?? {})
        };

        // Refresh billing status after billing is saved
        await this.checkPolicyHasBilling();

        this.currentStepIndex = 2; // Move to Documents step
        this.showToast("Success", "Billing information saved successfully", "success");
    }

    handleBackClick() {
        if (this.currentStepIndex > 0) {
            this.currentStepIndex--;

            // Clear preselected account data when going back to CAO step
            if (this.currentStepIndex === 0) {
                this.preselectedAccountId = null;
                this.preselectedAccount = null;
                this.preselectedPolicyId = null;
                // Reset the "Use This Account" flag so duplicate check can reappear
                this.hasUsedExistingAccount = false;
                // Reset CAO account selection tracking
                this.isAccountSelectedInCAO = false;
                // Clear any existing duplicate data when going back
                this.hasDuplicate = false;
                this.duplicateAccount = null;
                this.duplicatePolicies = [];
                // Clear account and policy data when going back to account selection
                this.account = null;
                this.policy = null;
            }
        }
    }

    handleBillingBackClick() {
        try {
            // When going back from billing to account selection, preserve the policy data
            // so it can be preselected in the account selection flow
            if (this.policy) {
                this.preselectedAccountId = this.account?.Id;
                this.preselectedAccount = this.account;
                this.preselectedPolicyId = this.policy.Id;
            }
            
            // Preserve the current policy data for form restoration
            this.preservedPolicyFormData = this.policy;
            
            this.currentStepIndex = 0;
        } catch (error) {
            console.error('Error in handleBillingBackClick:', error);
            // Still navigate back even if there's an error
            this.currentStepIndex = 0;
        }
    }

    handleDocumentsBackClick() {
        // When going back from documents to billing, preserve all data
        this.currentStepIndex = 1;
    }

    handleDocumentsComplete(event) {
        const { success, message, error, statusUpdate, isPending } = event.detail;

        if (success) {
            // Only update the status field, preserve all other fields including billing company
            if (statusUpdate && this.policy) {
                this.policy = {
                    ...this.policy,
                    VRNA__Status__c: statusUpdate.status
                };
            }

            // Check if policy moved to Pending due to validation error
            if (isPending) {
                // Show pending status with auto-dismiss toast
                this.summaryMessage = 'Your Submission is Pending';
                this.summaryMessageType = 'warning';
                
                // Show warning toast (auto-dismiss after ~3 seconds like success)
                this.showToast("Submission Pending", message, "warning");
            } else {
                // Show success message
                this.summaryMessage = 'Your submission has been successfully completed';
                this.summaryMessageType = 'success';
                
                // Show success toast (auto-dismiss)
                this.showToast("Success", message, "success");
            }
            this.currentStepIndex = 3;
            
            // Dispatch completion event for parent components (e.g., modal close)
            // this.dispatchEvent(new CustomEvent('submissioncomplete', {
            //     detail: {
            //         accountId: this.account?.Id,
            //         policyId: this.policy?.Id
            //     }
            // }));
        } else {
            // Clear any existing timeout before setting a new one
            if (this.errorTimeoutId) {
                clearTimeout(this.errorTimeoutId);
                this.errorTimeoutId = null;
            }
            
            this.errorTitle = "Error";
            this.errorMessage = "Failed to submit policy: " + error;
            
            // Auto-hide error after 10 seconds
            this.errorTimeoutId = setTimeout(() => {
                this.errorMessage = null;
                this.errorTitle = null;
                this.errorTimeoutId = null;
            }, 10000);
        }
    }

    /**
     * Extracts error message from various Apex error formats
     * @param {Object} error - The error object from Apex
     * @returns {string} The extracted error message
     */
    extractErrorMessage(error) {
        if (!error) {
            return 'An unknown error occurred';
        }

        // If error is a string, return it
        if (typeof error === 'string') {
            return error;
        }

        // Check for page-level errors (validation rules)
        if (error.body?.pageErrors?.length > 0) {
            return error.body.pageErrors.map(e => e.message).join(' ');
        }

        // Check for output errors (DML errors)
        if (error.body?.output?.errors?.length > 0) {
            return error.body.output.errors.map(e => e.message).join(' ');
        }

        // Check for field-level errors
        if (error.body?.output?.fieldErrors) {
            const fieldErrorMessages = [];
            Object.values(error.body.output.fieldErrors).forEach(fieldErrors => {
                fieldErrors.forEach(err => fieldErrorMessages.push(err.message));
            });
            if (fieldErrorMessages.length > 0) {
                return fieldErrorMessages.join(' ');
            }
        }

        // Standard error message from Apex
        if (error.body?.message) {
            return error.body.message;
        }

        // JavaScript error message
        if (error.message) {
            return error.message;
        }

        // Last fallback
        return 'An unknown error occurred';
    }

    showToast(title, message, variant) {
        // Only show toast for success/warning, not errors
        if (variant !== 'error') {
            const event = new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            });
            this.dispatchEvent(event);
            
            // Clear error on success
            this.errorMessage = null;
            this.errorTitle = null;
        } else {
            // For errors, show banner instead of toast
            // Clear any existing timeout before setting a new one
            if (this.errorTimeoutId) {
                clearTimeout(this.errorTimeoutId);
                this.errorTimeoutId = null;
            }
            
            this.errorTitle = title;
            this.errorMessage = message;
            
            // Auto-hide error after 10 seconds
            this.errorTimeoutId = setTimeout(() => {
                this.errorMessage = null;
                this.errorTitle = null;
                this.errorTimeoutId = null;
            }, 10000);
        }
    }
    
    handleCloseError() {
        // Clear timeout if user manually closes error
        if (this.errorTimeoutId) {
            clearTimeout(this.errorTimeoutId);
            this.errorTimeoutId = null;
        }
        this.errorMessage = null;
        this.errorTitle = null;
    }

    handleShowToast(event) {
        const { title, message, variant } = event.detail;
        this.showToast(title, message, variant);
    }
    
    handleShowError(event) {
        const { title, message } = event.detail;
        
        // Clear any existing timeout before setting a new one
        if (this.errorTimeoutId) {
            clearTimeout(this.errorTimeoutId);
            this.errorTimeoutId = null;
        }
        
        this.errorTitle = title;
        this.errorMessage = message;
        
        // Scroll to error banner after DOM updates
        setTimeout(() => {
            const errorBanner = this.template.querySelector('[data-section="error-banner"]');
            if (errorBanner) {
                errorBanner.scrollIntoView({ behavior: 'smooth', block: 'start' });
            }
        }, 100);
        
        // Auto-hide error after 10 seconds
        this.errorTimeoutId = setTimeout(() => {
            this.errorMessage = null;
            this.errorTitle = null;
            this.errorTimeoutId = null;
        }, 10000);
    }

    handleDuplicateData(event) {
        const previousDuplicateAccountId = this.duplicateAccount?.Id;
        const newDuplicateAccountId = event.detail.duplicateAccount?.Id;

        this.hasDuplicate = event.detail.hasDuplicate;
        this.duplicateAccount = event.detail.duplicateAccount;
        this.duplicatePolicies = event.detail.duplicatePolicies;

        // If a new duplicate account is detected (different from previous), reset the flag
        if (this.hasDuplicate && previousDuplicateAccountId !== newDuplicateAccountId) {
            this.hasUsedExistingAccount = false;
        }

        // If no duplicate is detected, also reset the flag so it can show for future duplicates
        if (!this.hasDuplicate) {
            this.hasUsedExistingAccount = false;
        }
    }

    handleOpenAccountSelection(event) {
        // Set the preselected account data for the CAO controller
        this.preselectedAccountId = event.detail.preselectedAccountId;
        this.preselectedAccount = event.detail.preselectedAccount;

        // Mark that "Use This Account" has been used
        this.hasUsedExistingAccount = true;

    }

    handleAccountDeselected() {
        // Clear preselected account data when account is deselected
        this.preselectedAccountId = null;
        this.preselectedAccount = null;

        // Reset the "Use This Account" flag so duplicate check can reappear
        this.hasUsedExistingAccount = false;
        
        // Reset CAO account selection tracking
        this.isAccountSelectedInCAO = false;
        
        // Reset LOB selection to hide upload section
        this.selectedLOB = '';
    }

    handleAccountSelectedInCAO() {
        // Track when an account is selected in the CAO controller
        this.isAccountSelectedInCAO = true;
    }

    /**
     * Handle prefill event from ri_PolicyUploadAndPreview component
     */
    handlePrefill(event) {
        try {
            const eventDetail = event.detail || {};
            const { prefillData, documentData, error } = eventDetail;
            
            if (error) {
                console.error('Prefill error received:', error);
                // Don't show parsing errors in the banner - they're already shown in the document preview area
                // Only log the error, don't set errorMessage/errorTitle
                // The error is already displayed in ri_DocumentPreview via parsingError prop
                return;
            }
            
            if (!prefillData) {
                console.error('No prefill data received');
                // Clear any existing timeout before setting a new one
                if (this.errorTimeoutId) {
                    clearTimeout(this.errorTimeoutId);
                    this.errorTimeoutId = null;
                }
                
                this.errorTitle = 'Error';
                this.errorMessage = 'No prefill data available.';
                
                // Auto-hide error after 10 seconds
                this.errorTimeoutId = setTimeout(() => {
                    this.errorMessage = null;
                    this.errorTitle = null;
                    this.errorTimeoutId = null;
                }, 10000);
                return;
            }
            
            // Store document data for VDoc upload after CAO completion
            if (documentData) {
                this.documentData = documentData;
            }
            
            // Get the current form component based on the step
            if (this.isStepCAO) {
                // Prefill the CAO (Account & Policy Details) form
                this.prefillCAOForm(prefillData);
            } else {
                // Clear any existing timeout before setting a new one
                if (this.errorTimeoutId) {
                    clearTimeout(this.errorTimeoutId);
                    this.errorTimeoutId = null;
                }
                
                this.errorTitle = 'Error';
                this.errorMessage = 'Please navigate to the Account & Policy Details step to prefill the form.';
                
                // Auto-hide error after 10 seconds
                this.errorTimeoutId = setTimeout(() => {
                    this.errorMessage = null;
                    this.errorTitle = null;
                    this.errorTimeoutId = null;
                }, 10000);
            }
            
        } catch (error) {
            console.error('Error in handlePrefill:', error);
            // Clear any existing timeout before setting a new one
            if (this.errorTimeoutId) {
                clearTimeout(this.errorTimeoutId);
                this.errorTimeoutId = null;
            }
            
            this.errorTitle = 'Error';
            this.errorMessage = 'An error occurred while processing prefill data.';
            
            // Auto-hide error after 10 seconds
            this.errorTimeoutId = setTimeout(() => {
                this.errorMessage = null;
                this.errorTitle = null;
                this.errorTimeoutId = null;
            }, 10000);
        }
    }

    /**
     * Prefill the CAO form with extracted data
     */
    prefillCAOForm(prefillData) {
        try {            
            // Prefill the form fields directly
            this.prefillFormFields(prefillData);
            
        } catch (error) {
            console.error('Error prefilling CAO form:', error);
            // Clear any existing timeout before setting a new one
            if (this.errorTimeoutId) {
                clearTimeout(this.errorTimeoutId);
                this.errorTimeoutId = null;
            }
            
            this.errorTitle = 'Error';
            this.errorMessage = 'Failed to prefill form.';
            
            // Auto-hide error after 10 seconds
            this.errorTimeoutId = setTimeout(() => {
                this.errorMessage = null;
                this.errorTitle = null;
                this.errorTimeoutId = null;
            }, 10000);
        }
    }

    /**
     * Prefill form fields directly
     */
    prefillFormFields(prefillData) {
        try {
            // Get the CAO controller to access the form
            const caoController = this.template.querySelector('c-ri-_-quick-submission-cao-controller');

            if (!caoController) {
                console.error('CAO controller not found');
                return;
            }
            
            // Pass the prefill data to the CAO controller
            if (typeof caoController.handlePrefillData === 'function') {
                caoController.handlePrefillData(prefillData);
                this.showToast('Success', 'Form prefilled successfully!', 'success');
            } else {
                console.error('handlePrefillData method not available on CAO controller');
                // Clear any existing timeout before setting a new one
                if (this.errorTimeoutId) {
                    clearTimeout(this.errorTimeoutId);
                    this.errorTimeoutId = null;
                }
                
                this.errorTitle = 'Error';
                this.errorMessage = 'Prefill method not available.';
                
                // Auto-hide error after 10 seconds
                this.errorTimeoutId = setTimeout(() => {
                    this.errorMessage = null;
                    this.errorTitle = null;
                    this.errorTimeoutId = null;
                }, 10000);
            }
            
        } catch (error) {
            console.error('Error prefilling form fields:', error);
            // Clear any existing timeout before setting a new one
            if (this.errorTimeoutId) {
                clearTimeout(this.errorTimeoutId);
                this.errorTimeoutId = null;
            }
            
            this.errorTitle = 'Error';
            this.errorMessage = 'Failed to prefill form fields.';
            
            // Auto-hide error after 10 seconds
            this.errorTimeoutId = setTimeout(() => {
                this.errorMessage = null;
                this.errorTitle = null;
                this.errorTimeoutId = null;
            }, 10000);
        }
    }

    /**
     * Handle clear form data when reupload is clicked
     */
    handleClearFormData() {
        try {
            // Get the CAO controller to access the form
            const caoController = this.template.querySelector('c-ri-_-quick-submission-cao-controller');

            if (!caoController) {
                console.error('CAO controller not found');
                return;
            }
            
            // Clear all form data
            if (typeof caoController.clearAllFormData === 'function') {
                caoController.clearAllFormData();
                console.log('Form data cleared successfully');
            } else {
                console.error('clearAllFormData method not available on CAO controller');
            }
            
        } catch (error) {
            console.error('Error clearing form data:', error);
        }
    }

    /**
     * Upload document to VDoc in the background without blocking the UI
     */
    uploadDocumentToVDocInBackground() {        
        // Use Promise.resolve().then() to run upload in background without blocking UI
        Promise.resolve().then(async () => {
            try {

                if (!this.documentData || !this.policy || !this.policy.Id) {
                    console.warn('Missing document data or policy ID for VDoc upload');
                    return;
                }

                // Get the document upload component
                const uploadComponent = this.template.querySelector('c-ri-_-policy-upload-and-preview');
                if (!uploadComponent) {
                    console.warn('Document upload component not found');
                    return;
                }

                // Call the VDoc upload method on the upload component
                const uploadResult = await uploadComponent.uploadDocumentToVDocAfterPolicyCreation(
                    this.policy.Id,
                    this.documentData
                );

                if (uploadResult && uploadResult.success) {
                    // Clear document data after successful upload
                    this.documentData = null;
                } else {
                    const errorMessage = uploadResult?.error || 'Unknown error';
                    console.error('Background VDoc upload failed:', errorMessage);
                }

            } catch (error) {
                console.error('Error in background uploadDocumentToVDoc:', error);
                // Show error toast but don't block the user
                // Show warning as toast (not error)
                this.showToast('Warning', 'Document upload to VDoc failed: ' + error.message, 'warning');
            }
        }).catch(error => {
            console.error('Promise error in background upload:', error);
        });
    }

}