import { LightningElement, api, track } from 'lwc';
import getPolicyDetails from '@salesforce/apex/RI_RenewalPreparationFormController.getPolicyDetails';
import getExistingRiskProfile from '@salesforce/apex/RI_RenewalPreparationFormController.getExistingRiskProfile';
import submitRenewalPreparation from '@salesforce/apex/RI_RenewalPreparationFormController.submitRenewalPreparation';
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
        interestedInFloodEarthquakeServiceLine: false
    };
    @track isSubmitting = false;

    drivingFrequencyOptions = [
        { label: 'Drive More', value: 'Drive More' },
        { label: 'Drive Less', value: 'Drive Less' },
        { label: 'No Change', value: 'No Change' }
    ];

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
                    policyName: policy.Name || 'N/A',
                    policyNumber: policy.VRNA__Policy_Number__c || 'N/A',
                    policyType: policy.VRNA__Policy_Type__c || 'N/A',
                    department: policy.VRNA__Department__c || 'N/A',
                    accountName: policy.VRNA__Account__r?.Name || 'N/A',
                    effectiveDate: policy.VRNA__Effective_Date__c ? this.formatDate(policy.VRNA__Effective_Date__c) : 'N/A',
                    renewalStatus: policy.Renewal_Preparation_Status__c || 'N/A',
                    riskProfile: policy.Risk_Profile__c || 'N/A'
                };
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

    async handleSubmit() {
        try {
            this.isSubmitting = true;
            
            const result = await submitRenewalPreparation({
                policyId: this.rowId,
                renewalData: this.formData
            });

            this.showToast('Success', result, 'success');
            
            // Dispatch completion event
            this.dispatchEvent(new CustomEvent('renewalprepcompleted', {
                detail: { message: result }
            }));
        } catch (error) {
            console.error('Error submitting renewal preparation:', error);
            this.showToast('Error', error.body?.message || 'Error submitting renewal preparation', 'error');
        } finally {
            this.isSubmitting = false;
        }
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

    get hasError() {
        return this.state.error !== null;
    }
}
