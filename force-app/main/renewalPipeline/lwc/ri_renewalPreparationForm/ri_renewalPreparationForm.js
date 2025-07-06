import { LightningElement, api, track } from 'lwc';
import getPolicyDetails from '@salesforce/apex/RI_RenewalPreparationFormController.getPolicyDetails';
import getExistingRiskProfile from '@salesforce/apex/RI_RenewalPreparationFormController.getExistingRiskProfile';
import submitRenewalPreparation from '@salesforce/apex/RI_RenewalPreparationFormController.submitRenewalPreparation';
import createRenewalPrepOutreachAndSendEmail from '@salesforce/apex/RI_RenewalPreparationFormController.createRenewalPrepOutreachAndSendEmail';
import updateStatusToPolicyReview from '@salesforce/apex/RI_RenewalPreparationFormController.updateStatusToPolicyReview';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class RiRenewalPreparationForm extends LightningElement {
    @api rowId;
    @track state = {
        isLoading: true,
        error: null
    };
    @track policyInfo = null;
    @track formData = {
        recentClaim: false,
        changeInContact: false,
        changeInUser: false,
        policyReEvaluationRequested: false,
        changeInVehicle: false,
        driveMoreOrLess: '',
        vehicleForDelivery: false,
        usageBasedInsurance: false,
        recentTrafficViolation: false,
        roadsideRentalReimbursement: false,
        youthfulDriver: false,
        renovationsInLast12Months: false,
        newValuablesAdded: false,
        updatedSafetyFeatures: false,
        rentedProperty: false,
        smartHomeDevices: false,
        interestedInFloodEarthquakeServiceLine: false,
        isAgentSubmitted: true
    };
    @track isSubmitting = false;
    @track isFormSaved = false;
    @track submitError = ''; // For showing submission errors
    @track successMessage = ''; // For showing success messages
    @track showFormSection = true; // Control form section visibility
    @track renewalComparisonSummary = null;
    @track policySummary = null;

    drivingFrequencyOptions = [
        { label: 'Drive More', value: 'Drive More' },
        { label: 'Drive Less', value: 'Drive Less' },
        { label: 'No Change', value: 'No Change' }
    ];

    // Computed property for policy review content
    get policyReviewContent() {
        if (this.renewalComparisonSummary) {
            return this.cleanContent(this.renewalComparisonSummary);
        } else if (this.policySummary) {
            return this.cleanContent(this.policySummary);
        } else {
            return '<div class="warning-message"><p><strong>Warning:</strong> The current policy doesn\'t have any renewal comparison summary or policy summary available.</p></div>';
        }
    }

    // Computed property for policy review title
    get policyReviewTitle() {
        if (this.renewalComparisonSummary) {
            return 'Renewal Comparison Summary';
        } else if (this.policySummary) {
            return 'Policy Summary';
        } else {
            return 'No Summary Available';
        }
    }

    connectedCallback() {
        this.loadPolicyDetails();
    }

    async loadPolicyDetails() {
        try {
            this.state.isLoading = true;
            this.state.error = null;

            const [policy, existingRiskProfile] = await Promise.all([
                getPolicyDetails({ policyId: this.rowId }),
                getExistingRiskProfile({ policyId: this.rowId })
            ]);

            if (policy) {
                this.policyInfo = {
                    accountName: policy.VRNA__Account__r?.Name || 'N/A',
                    policyName: policy.Name || 'N/A',
                    status: policy.VRNA__Status__c || 'N/A',
                    policyNumber: policy.VRNA__Policy_Number__c || 'N/A',
                    policyType: policy.VRNA__Policy_Type__c || 'N/A',
                    department: policy.VRNA__Department__c || 'N/A',
                    effectiveDate: policy.VRNA__Effective_Date__c ? this.formatDate(policy.VRNA__Effective_Date__c) : 'N/A',
                };

                // Extract renewal comparison summary and policy summary from policy fields
                this.renewalComparisonSummary = policy.Comparison_Summary__c || null;
                this.policySummary = policy.Policy_Summary__c || null;
            } else {
                this.state.error = 'No policy details found';
            }

            // Load existing risk profile data if available
            if (existingRiskProfile) {
                this.formData = { ...this.formData, ...existingRiskProfile };
            }
        } catch (error) {
            console.error('Error loading policy details:', error);
            this.state.error = error.body?.message || 'Error loading policy details';
        } finally {
            this.state.isLoading = false;
        }
    }

    get isPersonalAuto() {
        return this.policyInfo?.department === 'Personal' && this.policyInfo?.policyType === 'Personal Auto';
    }

    get isPropertyPolicy() {
        const propertyTypes = ['Homeowners', 'Condominium', 'Dwelling Fire'];
        return this.policyInfo?.department === 'Personal' && propertyTypes.includes(this.policyInfo?.policyType);
    }

    handleFormChange(event) {
        const { name, value, checked } = event.target;
        this.formData[name] = event.target.type === 'checkbox' ? checked : value;
    }

    async handleSave() {
        // Clear any previous messages
        this.submitError = '';
        this.successMessage = '';

        this.isSubmitting = true;

        try {
            // First save the renewal preparation
            const result = await submitRenewalPreparation({
                policyId: this.rowId,
                renewalData: this.formData
            });

            // Update the policy status to Policy Review
            if (this.policyInfo.status === 'Renewal Prep') {
                await updateStatusToPolicyReview({ policyId: this.rowId });
            }

            this.isFormSaved = true;
            this.successMessage = 'Renewal preparation saved successfully.';
            this.showFormSection = false; // Collapse the form section
            // Clear success message after 5 seconds
            setTimeout(() => {
                this.successMessage = '';
            }, 5000);
        } catch (error) {
            let errorMessage = 'Failed to save renewal preparation: ';

            if (error.body && error.body.message) {
                errorMessage += error.body.message;
            } else if (error.message) {
                errorMessage += error.message;
            } else {
                errorMessage += 'Unknown error occurred.';
            }

            this.submitError = errorMessage;
            // Scroll to the error element
            this.scrollToSubmitError();
        } finally {
            this.isSubmitting = false;
        }
    }

    async handleSaveAndSendEmail() {
        // Clear any previous messages
        this.submitError = '';
        this.successMessage = '';

        this.isSubmitting = true;

        try {
            // First save the renewal preparation
            const saveResult = await submitRenewalPreparation({
                policyId: this.rowId,
                renewalData: this.formData
            });

            // Update the policy status to Policy Review
            if (this.policyInfo.status === 'Renewal Prep') {
                await updateStatusToPolicyReview({ policyId: this.rowId });
            }

            // Then send the email
            const emailResult = await createRenewalPrepOutreachAndSendEmail({ policyId: this.rowId });

            this.isFormSaved = true;
            this.successMessage = 'Renewal preparation saved and email sent successfully.';
            this.showFormSection = false; // Collapse the form section
            // Clear success message after 5 seconds
            setTimeout(() => {
                this.successMessage = '';
            }, 5000);
        } catch (error) {
            console.error('Error saving and sending email:', error);
            let errorMessage = 'Failed to save and send email: ';

            if (error.body && error.body.message) {
                errorMessage += error.body.message;
            } else if (error.message) {
                errorMessage += error.message;
            } else {
                errorMessage += 'Unknown error occurred.';
            }

            this.submitError = errorMessage;
            // Scroll to the error element
            this.scrollToSubmitError();
        } finally {
            this.isSubmitting = false;
        }
    }

    handleRenewPolicy() {
        // Close the current modal and open the renew modal in parent
        this.dispatchEvent(new CustomEvent('openrenewmodal', {
            detail: {
                policyId: this.rowId
            }
        }));
    }

    // Method to expand form section
    handleExpandForm() {
        this.showFormSection = true;
        this.submitError = '';
        this.successMessage = '';
    }

    handleCancel() {
        this.closeForm();
    }

    closeForm() {
        // Check if there are unsaved changes
        if (this.hasUnsavedChanges() && !this.isFormSaved) {
            // Show confirmation dialog
            if (confirm('You have unsaved changes. Are you sure you want to close without saving?')) {
                this.confirmedClose();
            }
        } else {
            // No changes, close immediately
            this.confirmedClose();
        }
    }

    confirmedClose() {
        // Dispatch close event to parent component
        this.dispatchEvent(new CustomEvent('close', {
            detail: {
                policyId: this.rowId
            }
        }));
    }

    hasUnsavedChanges() {
        // Check if any form data has been modified from default values
        const defaultFormData = {
            recentClaim: false,
            changeInContact: false,
            changeInUser: false,
            policyReEvaluationRequested: false,
            changeInVehicle: false,
            driveMoreOrLess: '',
            vehicleForDelivery: false,
            usageBasedInsurance: false,
            recentTrafficViolation: false,
            roadsideRentalReimbursement: false,
            youthfulDriver: false,
            renovationsInLast12Months: false,
            newValuablesAdded: false,
            updatedSafetyFeatures: false,
            rentedProperty: false,
            smartHomeDevices: false,
            interestedInFloodEarthquakeServiceLine: false,
            isAgentSubmitted: true
        };

        return Object.keys(this.formData).some(key =>
            this.formData[key] !== defaultFormData[key]
        );
    }

    scrollToSubmitError() {
        // Wait for the next tick to ensure errors are rendered
        setTimeout(() => {
            const errorElement = this.template.querySelector('.submission-error');
            if (errorElement) {
                errorElement.scrollIntoView({
                    behavior: 'smooth',
                    block: 'center'
                });
                errorElement.focus();
            }
        }, 100);
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }

    formatDate(dateValue) {
        if (!dateValue) return 'N/A';
        const date = new Date(dateValue);
        return date.toLocaleDateString();
    }

    cleanContent(content) {
        return content.replace(/^```html\s*|\s*```$/g, '');
    }

    get hasError() {
        return this.state.error !== null;
    }

    getInitialFormData() {
        return {
            recentClaim: false,
            changeInContact: false,
            changeInUser: false,
            policyReEvaluationRequested: false,
            changeInVehicle: false,
            driveMoreOrLess: '',
            vehicleForDelivery: false,
            usageBasedInsurance: false,
            recentTrafficViolation: false,
            roadsideRentalReimbursement: false,
            youthfulDriver: false,
            renovationsInLast12Months: false,
            newValuablesAdded: false,
            updatedSafetyFeatures: false,
            rentedProperty: false,
            smartHomeDevices: false,
            interestedInFloodEarthquakeServiceLine: false,
            isAgentSubmitted: true
        };
    }
}
