import { LightningElement, track, api } from 'lwc';

export default class Ri_SubmissionTab extends LightningElement {
    @api wonQuotes = [];
    @api recordId;
    
    @track modals = {
        policyInformation: false,
        billingInformation: false,
        complianceInformation: false
    };
    
    @track formData = {
        policyInformation: {
            issuingCarrier: '',
            billingCompany: '',
            policyEffectiveDate: '',
            policyExpirationDate: '',
            policyBoundDate: '',
            policyNumber: '',
            premium: '',
            address: ''
        },
        billingInformation: {},
        complianceInformation: {}
    };
    
    @track steps = [
        {
            label: 'Verify and provide policy information.',
            state: 'new',
            modalKey: 'policyInformation'
        },
        {
            label: 'Provide your billing information.',
            state: 'new',
            modalKey: 'billingInformation'
        },
        {
            label: 'Provide documents and compliance information.',
            state: 'new',
            modalKey: 'complianceInformation'
        }
    ];

    get firstWonQuote() {
        return this.wonQuotes && this.wonQuotes.length > 0 ? this.wonQuotes[0] : null;
    }

    get carrierName() {
        return this.firstWonQuote ? this.firstWonQuote.CarrierName : 'N/A';
    }

    get premium() {
        return this.firstWonQuote ? this.firstWonQuote.Premium__c : 'N/A';
    }
    
    get processedSteps() {
        return this.steps.map((step, i) => {
            let icon = '';
            let iconClass = 'step-checkmark';
            let badgeLabel = '';
            let badgeClass = '';
            let showBadge = false;
            let showEdit = false;
            let showAdd = false;

            if (step.state === 'complete') {
                icon = '✓';
                iconClass += ' step-complete';
                badgeLabel = 'All Set';
                badgeClass = 'all-set-badge';
                showBadge = true;
                showEdit = true;
            } else if (step.state === 'incomplete') {
                icon = '!';
                iconClass += ' step-incomplete';
                badgeLabel = 'Incomplete';
                badgeClass = 'incomplete-badge';
                showBadge = true;
                showEdit = true;
            } else if (step.state === 'new') {
                icon = '✓';
                iconClass += ' step-new';
                showAdd = true;
            }

            let connectorClass = i === this.steps.length - 1 ? 'step-connector last-connector' : 'step-connector';

            return {
                ...step,
                icon,
                iconClass,
                badgeLabel,
                badgeClass,
                showBadge,
                showEdit,
                showAdd,
                connectorClass,
                stepIndex: i
            };
        });
    }

    connectedCallback() {
        console.log('Won Quotes', JSON.stringify(this.wonQuotes));
        this.initializePolicyInformationData();
        this.updateStepStates();
    }

    initializePolicyInformationData() {
        if (this.firstWonQuote) {
            this.formData.policyInformation = {
                issuingCarrier: this.firstWonQuote.CarrierName || '',
                billingCompany: '',
                policyEffectiveDate: '',
                policyExpirationDate: '',
                policyBoundDate: '',
                policyNumber: '',
                premium: this.firstWonQuote.Premium__c || '',
                address: ''
            };
        }
    }

    hasConnector(i) {
        return i < this.steps.length - 1;
    }

    getStepIcon(step) {
        return step.complete ? '✓' : '!';
    }

    getStepClass(step) {
        return step.complete ? 'step-checkmark step-complete' : 'step-checkmark step-incomplete';
    }

    handleAddDetails(event) {
        const stepIndex = event.currentTarget.dataset.stepIndex;
        this.openModal(stepIndex);
    }

    handleEditDetails(event) {
        const stepIndex = event.currentTarget.dataset.stepIndex;
        this.openModal(stepIndex);
    }

    openModal(stepIndex) {
        const step = this.steps[stepIndex];
        this.modals[step.modalKey] = true;
    }

    handleClosePolicyInformation() {
        this.modals.policyInformation = false;
        this.updateStepStates();
    }

    handleCloseBillingInformation() {
        this.modals.billingInformation = false;
        this.updateStepStates();
    }

    handleCloseComplianceInformation() {
        this.modals.complianceInformation = false;
        this.updateStepStates();
    }

    // Method to update form data from child components
    updateFormData(modalKey, data) {
        this.formData[modalKey] = { ...data };
        this.updateStepStates();
    }

    // Method to determine step state based on form data
    updateStepStates() {
        this.steps = this.steps.map(step => {
            const formData = this.formData[step.modalKey];
            const isFormEmpty = !formData || Object.keys(formData).length === 0;
            const isFormComplete = this.isFormComplete(formData, step.modalKey);
            const isFormPartiallyFilled = !isFormEmpty && !isFormComplete;

            if (isFormEmpty) {
                step.state = 'new';
            } else if (isFormPartiallyFilled) {
                step.state = 'incomplete';
            } else if (isFormComplete) {
                step.state = 'complete';
            }

            return step;
        });
    }

    // Method to check if form is complete based on modal type
    isFormComplete(formData, modalKey) {
        if (!formData || Object.keys(formData).length === 0) {
            return false;
        }

        switch (modalKey) {
            case 'policyInformation':
                // Check all required fields for policy information
                const requiredPolicyFields = [
                    'issuingCarrier', 
                    'billingCompany', 
                    'policyEffectiveDate', 
                    'policyExpirationDate', 
                    'policyBoundDate',
                    'policyNumber', 
                    'premium',
                    'address'
                ];
                return requiredPolicyFields.every(field => 
                    formData[field] && formData[field].toString().trim() !== ''
                );
            case 'billingInformation':
                // Add validation logic for billing information
                return formData.billingAddress && formData.paymentMethod && formData.billingFrequency;
            case 'complianceInformation':
                // Add validation logic for compliance information
                return formData.documents && formData.complianceCheck && formData.certifications;
            default:
                return false;
        }
    }

    // Method to get form data for a specific step (for edit mode)
    getFormDataForStep(stepIndex) {
        const step = this.steps[stepIndex];
        return this.formData[step.modalKey] || {};
    }

    // Handle form updates from child components
    handleFormUpdate(event) {
        const { modalKey, formData } = event.detail;
        this.updateFormData(modalKey, formData);
        
        // Close the modal after form update
        this.modals[modalKey] = false;
    }
}