import LightningModal from 'lightning/modal';
import { api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import getPolicyRecordTypeId from '@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId';
import getDepartmentForLobOrAccount from '@salesforce/apex/RI_QuickProposal.getDepartmentForLobOrAccount';
import createAccountOrPolicy from '@salesforce/apex/RI_QuickProposal.createAccountOrPolicy';
import upsertProductOffering from '@salesforce/apex/RI_ProductOfferingsController.upsertProductOffering';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import ACCOUNT_RECORD_TYPE from '@salesforce/schema/Account.Record_Type_Initial__c';

export default class RiAddPolicyOpportunityModal extends LightningModal {
    @api accountId;
    @api recordId; // Policy ID if creating from policy page

    @track policyType = ''; // 'new' or 'crosssell'
    @track isCurrentlyInsuredValue = ''; // 'Yes', 'No', or ''
    @track showForm = false; // Controls whether to show selection or form
    @track formData = {
        policyCoverage: '',
        effectiveDate: '',
        expirationDate: '',
        currentPremium: '',
        currentCarrier: '',
        followUpDate: ''
    };
    @track formErrors = {};
    @track isLoading = false;
    @track errorMessage = ''; // For displaying error messages inside modal
    errorMessageTimeout;
    @track policyCoverageOptions = [];
    @track policyRecordTypeId;
    @track department = '';

    connectedCallback() {
        // Reset form when modal opens
        this.resetForm();
    }

    resetForm() {
        this.policyType = '';
        this.isCurrentlyInsuredValue = '';
        this.showForm = false;
        this.errorMessage = '';
        // Clear any pending timeout
        if (this.errorMessageTimeout) {
            clearTimeout(this.errorMessageTimeout);
            this.errorMessageTimeout = null;
        }
        this.formData = {
            policyCoverage: '',
            effectiveDate: '',
            expirationDate: '',
            currentPremium: '',
            currentCarrier: '',
            followUpDate: ''
        };
        this.formErrors = {};
    }

    // Get account department to determine policy record type
    @wire(getRecord, { 
        recordId: '$accountId', 
        fields: [ACCOUNT_RECORD_TYPE] 
    })
    wiredAccount({ error, data }) {
        if (data) {
            const recordTypeInitial = getFieldValue(data, ACCOUNT_RECORD_TYPE);
            if (recordTypeInitial === 'Individual') {
                this.department = 'Personal';
            } else if (recordTypeInitial === 'Business') {
                this.department = 'Commercial';
            }
            // Update policy record type when department is determined
            if (this.department) {
                this.updatePolicyRecordType();
            }
        } else if (error) {
            console.error('Error fetching account:', error);
        }
    }

    // Get policy record type ID based on department
    @wire(getPolicyRecordTypeId, { lob: '$department', selectedAccountId: '$accountId' })
    wiredPolicyRecordTypeId({ data, error }) {
        if (data) {
            this.policyRecordTypeId = data;
        } else if (error) {
            console.error('Error fetching policy record type:', error);
        }
    }

    // Get policy coverage picklist values
    @wire(getPicklistValues, {
        recordTypeId: '$policyRecordTypeId',
        fieldApiName: POLICY_TYPE_FIELD
    })
    wiredPolicyCoverageOptions({ data, error }) {
        if (data) {
            this.policyCoverageOptions = data.values.map((item) => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error fetching policy coverage options:', error);
            this.policyCoverageOptions = [];
        }
    }

    updatePolicyRecordType() {
        // This will trigger the wire to get policy record type
        // The wire is reactive to department changes
    }

    get policyTypeOptions() {
        return [
            { label: 'New Policy', value: 'new' },
            { label: 'Cross-Sell Opportunity', value: 'crosssell' }
        ];
    }

    get policyTypeLabel() {
        return this.policyType === 'new' ? 'New Policy' : 'Cross-Sell Opportunity';
    }

    get formHeaderLabel() {
        return `Add ${this.policyTypeLabel}`;
    }

    get isCrossSellSelected() {
        return this.policyType === 'crosssell';
    }

    get isNewPolicySelected() {
        return this.policyType === 'new';
    }

    get isNewPolicyChecked() {
        return this.policyType === 'new';
    }

    get isCrossSellChecked() {
        return this.policyType === 'crosssell';
    }

    // Dynamic class for New Policy card
    get newPolicyCardClass() {
        return this.policyType === 'new' 
            ? 'selection-card selected' 
            : 'selection-card';
    }

    // Dynamic class for Cross-Sell card
    get crossSellCardClass() {
        return this.policyType === 'crosssell' 
            ? 'selection-card selected' 
            : 'selection-card';
    }

    // Click handler for New Policy card
    handleSelectNewPolicy() {
        this.policyType = 'new';
        this.isCurrentlyInsuredValue = '';
        this.formData.expirationDate = '';
        this.formData.currentPremium = '';
        this.formData.currentCarrier = '';
        this.formData.followUpDate = '';
        this.formErrors = {};
        this.errorMessage = ''; // Clear any previous errors
        this.showForm = true; // Immediately show the form
    }

    // Click handler for Cross-Sell card
    handleSelectCrossSell() {
        this.policyType = 'crosssell';
        this.formErrors = {};
        this.errorMessage = ''; // Clear any previous errors
        this.showForm = true; // Immediately show the form
    }

    get currentlyInsuredOptions() {
        return [
            { label: 'Yes', value: 'Yes' },
            { label: 'No', value: 'No' }
        ];
    }

    get showCurrentlyInsuredFields() {
        return this.policyType === 'crosssell' && this.isCurrentlyInsuredValue === 'Yes';
    }

    get showFollowUpField() {
        return this.policyType === 'crosssell' && this.isCurrentlyInsuredValue === 'No';
    }

    // Removed isNextDisabled getter - Next button is no longer needed

    get modalHeadingId() {
        return this.showForm ? 'modal-heading-form' : 'modal-heading-selection';
    }

    get isSaveDisabled() {
        // For new policy: require policyCoverage and effectiveDate
        if (this.policyType === 'new') {
            return !this.formData.policyCoverage || !this.formData.effectiveDate;
        }
        // For cross-sell: require policyCoverage only
        if (this.policyType === 'crosssell') {
            if (!this.formData.policyCoverage || !this.isCurrentlyInsuredValue) {
                return true;
            }
            if (this.isCurrentlyInsuredValue === 'Yes') {
                return !this.formData.expirationDate || !this.formData.currentPremium || !this.formData.currentCarrier;
            } else {
                return !this.formData.followUpDate;
            }
        }
        return true;
    }

    handlePolicyTypeChange(event) {
        // Handle both native radio inputs (event.target.value) and lightning-radio-group (event.detail.value)
        this.policyType = event.target.value || event.detail?.value;
        this.isCurrentlyInsuredValue = '';
        // Clear cross-sell specific fields when switching to new policy
        if (this.policyType === 'new') {
            this.formData.expirationDate = '';
            this.formData.currentPremium = '';
            this.formData.currentCarrier = '';
            this.formData.followUpDate = '';
        }
        this.formErrors = {};
    }

    // Removed handleNext() - cards now open form directly

    handleBack() {
        this.showForm = false;
        this.errorMessage = ''; // Clear error message
        this.policyType = ''; // Deselect the card when going back
        // Clear form data
        this.formData = {
            policyCoverage: '',
            effectiveDate: '',
            expirationDate: '',
            currentPremium: '',
            currentCarrier: '',
            followUpDate: ''
        };
        this.isCurrentlyInsuredValue = '';
        this.formErrors = {};
    }

    handleCurrentlyInsuredChange(event) {
        this.isCurrentlyInsuredValue = event.detail.value;
        // Clear fields when toggling
        if (this.isCurrentlyInsuredValue === 'No') {
            this.formData.expirationDate = '';
            this.formData.currentPremium = '';
            this.formData.currentCarrier = '';
        } else if (this.isCurrentlyInsuredValue === 'Yes') {
            this.formData.followUpDate = '';
        }
        this.formErrors = {};
    }

    handleFieldChange(event) {
        // Handle both combobox (uses name) and input fields (uses data-field)
        const fieldName = event.target.name || event.target.dataset.field;
        const value = event.detail ? event.detail.value : event.target.value;
        
        if (fieldName === 'policyCoverage') {
            this.formData.policyCoverage = value;
        } else {
            this.formData[fieldName] = value;
        }
        
        // Validate dates in real-time
        if (fieldName === 'expirationDate' && value) {
            const expDate = new Date(value);
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            expDate.setHours(0, 0, 0, 0);
            if (expDate <= today) {
                this.formErrors.expirationDate = 'Expiration date must be in the future';
            } else {
                delete this.formErrors.expirationDate;
            }
        } else if (fieldName === 'followUpDate' && value) {
            const followUpDate = new Date(value);
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            followUpDate.setHours(0, 0, 0, 0);
            if (followUpDate <= today) {
                this.formErrors.followUpDate = 'Follow-up date must be in the future';
            } else {
                delete this.formErrors.followUpDate;
            }
        } else if (fieldName === 'currentPremium' && value) {
            // Validate current premium is not negative
            // Remove currency formatting if present (e.g., "$", ",")
            const numericValue = value.toString().replace(/[^0-9.-]/g, '');
            const premiumValue = parseFloat(numericValue);
            
            if (isNaN(premiumValue)) {
                this.formErrors.currentPremium = 'Current premium must be a valid number';
            } else if (premiumValue < 0) {
                this.formErrors.currentPremium = 'Current premium cannot be negative';
            } else {
                delete this.formErrors.currentPremium;
            }
        } else {
            // Clear error for this field when user changes value
            if (this.formErrors[fieldName]) {
                delete this.formErrors[fieldName];
            }
        }
    }

    handleCarrierChange(event) {
        this.formData.currentCarrier = event.detail.recordId;
        // Clear error for this field when user selects a carrier
        if (this.formErrors.currentCarrier) {
            delete this.formErrors.currentCarrier;
        }
    }

    get carrierAccountFilterCriteria() {
        return {
            criteria: [
                {
                    fieldPath: "RecordType.DeveloperName",
                    operator: "eq",
                    value: "Carrier_Broker_Billing_Company"
                },
                {
                    fieldPath: "VRNA__Issuing_Carrier__c",
                    operator: "eq",
                    value: true
                }
            ],
            filterLogic: "1 AND 2"
        };
    }

    validateForm() {
        this.formErrors = {};
        let isValid = true;

        // Policy coverage is always required
        if (!this.formData.policyCoverage || (typeof this.formData.policyCoverage === 'string' && this.formData.policyCoverage.trim() === '')) {
            this.formErrors.policyCoverage = 'Policy coverage is required';
            isValid = false;
        }

        // Effective date is only required for new policies (not for cross-sell)
        if (this.policyType === 'new' && !this.formData.effectiveDate) {
            this.formErrors.effectiveDate = 'Effective date is required';
            isValid = false;
        }

        // For cross-sell opportunities
        if (this.policyType === 'crosssell') {
            if (!this.isCurrentlyInsuredValue) {
                this.formErrors.isCurrentlyInsured = 'Is it currently Insured? is required';
                isValid = false;
            } else if (this.isCurrentlyInsuredValue === 'Yes') {
                // If currently insured, require expiration date, current premium, and current carrier
                if (!this.formData.expirationDate) {
                    this.formErrors.expirationDate = 'Expiration date is required';
                    isValid = false;
                } else {
                    // Validate expiration date must be in the future
                    const expDate = new Date(this.formData.expirationDate);
                    const today = new Date();
                    today.setHours(0, 0, 0, 0);
                    expDate.setHours(0, 0, 0, 0);
                    if (expDate <= today) {
                        this.formErrors.expirationDate = 'Expiration date must be in the future';
                        isValid = false;
                    }
                }
                if (!this.formData.currentPremium || this.formData.currentPremium.toString().trim() === '') {
                    this.formErrors.currentPremium = 'Current premium is required';
                    isValid = false;
                } else {
                    // Validate current premium is not negative
                    // Remove currency formatting if present (e.g., "$", ",")
                    const numericValue = this.formData.currentPremium.toString().replace(/[^0-9.-]/g, '');
                    const premiumValue = parseFloat(numericValue);
                    
                    if (isNaN(premiumValue)) {
                        this.formErrors.currentPremium = 'Current premium must be a valid number';
                        isValid = false;
                    } else if (premiumValue < 0) {
                        this.formErrors.currentPremium = 'Current premium cannot be negative';
                        isValid = false;
                    }
                }
                if (!this.formData.currentCarrier || this.formData.currentCarrier.trim() === '') {
                    this.formErrors.currentCarrier = 'Current carrier is required';
                    isValid = false;
                }
            } else if (this.isCurrentlyInsuredValue === 'No') {
                // If not currently insured, require follow-up date
                if (!this.formData.followUpDate) {
                    this.formErrors.followUpDate = 'Follow-up date is required';
                    isValid = false;
                } else {
                    // Validate follow-up date must be in the future
                    const followUpDate = new Date(this.formData.followUpDate);
                    const today = new Date();
                    today.setHours(0, 0, 0, 0);
                    followUpDate.setHours(0, 0, 0, 0);
                    if (followUpDate <= today) {
                        this.formErrors.followUpDate = 'Follow-up date must be in the future';
                        isValid = false;
                    }
                }
            }
        }

        return isValid;
    }

    async handleSave() {
        if (!this.validateForm()) {
            return;
        }

        this.errorMessage = ''; // Clear any previous errors
        this.isLoading = true;
        try {
            if (this.policyType === 'new') {
                // Create new policy using RI_QuickProposal.createAccountOrPolicy
                const accountData = {
                    AccountId: this.accountId,
                    VRNA__Policy_Type__c: this.formData.policyCoverage,
                    VRNA__Effective_Date__c: this.formData.effectiveDate,
                    Creation_Source__c: 'PolicyQuickAdd'
                };

                const policyId = await createAccountOrPolicy({ accountData });
                
                this.showToast('Success', 'Policy created successfully', 'success');
                
                // Close modal and return result
                this.close({
                    saved: true,
                    policyId: policyId,
                    policyType: this.policyType,
                    accountId: this.accountId
                });
            } else if (this.policyType === 'crosssell') {
                // Create cross-sell opportunity using RI_ProductOfferingsController.upsertProductOffering
                const offering = {
                    Master_Account__c: this.accountId,
                    Master_Policy__c: this.recordId || null,
                    Opportunity_Source__c: this.recordId ? 'Policy' : 'Account',
                    Policy_Type__c: this.formData.policyCoverage,
                    Is_it_currently_Insured__c: this.isCurrentlyInsuredValue,
                };

                // Add currently insured fields
                if (this.isCurrentlyInsuredValue === 'Yes') {
                    offering.Current_Expiration__c = this.formData.expirationDate;
                    if (this.formData.currentPremium) {
                        // Remove currency formatting if present
                        const premiumValue = this.formData.currentPremium.toString().replace(/[^0-9.]/g, '');
                        offering.Current_Premium__c = premiumValue ? parseFloat(premiumValue) : null;
                    }
                    if (this.formData.currentCarrier) {
                        offering.Current_Carrier__c = this.formData.currentCarrier;
                    }
                } else if (this.isCurrentlyInsuredValue === 'No') {
                    // Add follow-up date if not currently insured
                    offering.Follow_Up_Date__c = this.formData.followUpDate;
                }

                const result = await upsertProductOffering({ offering: offering });
                
                this.showToast('Success', 'Cross-Sell Opportunity created successfully', 'success');
                
                // Close modal and return result
                this.close({
                    saved: true,
                    offeringId: result.Id,
                    policyId: result.Cross_Sell_Policy__c,
                    policyType: this.policyType,
                    accountId: this.accountId
                });
            }
        } catch (error) {
            console.error('Error saving policy/opportunity:', error);
            // Extract error message
            let errorMsg = 'Error creating policy/opportunity';
            if (error.body?.message) {
                errorMsg = error.body.message;
            } else if (error.message) {
                errorMsg = error.message;
            } else if (error.body?.pageErrors && error.body.pageErrors.length > 0) {
                errorMsg = error.body.pageErrors[0].message;
            }
            
            // Show error inside modal
            this.errorMessage = errorMsg;
            this.scrollToError();
            
            // Clear error message after 7 seconds
            this.clearErrorMessageAfterDelay();
        } finally {
            this.isLoading = false;
        }
    }

    handleClose() {
        // Clear any pending timeout
        if (this.errorMessageTimeout) {
            clearTimeout(this.errorMessageTimeout);
            this.errorMessageTimeout = null;
        }
        
        // Close the modal
        this.close();
    }

    disconnectedCallback() {
        // Clean up timeout when component is destroyed
        if (this.errorMessageTimeout) {
            clearTimeout(this.errorMessageTimeout);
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

    scrollToError() {
        if (this.errorMessage) {
            setTimeout(() => {
                const errorElement = this.template.querySelector('.error-message-container');
                if (errorElement) {
                    errorElement.scrollIntoView({ behavior: 'smooth', block: 'center' });
                }
            }, 100);
        }
    }

    clearErrorMessageAfterDelay() {
        // Clear any existing timeout
        if (this.errorMessageTimeout) {
            clearTimeout(this.errorMessageTimeout);
        }
        
        // Set new timeout to clear error message after 7 seconds
        this.errorMessageTimeout = setTimeout(() => {
            this.errorMessage = '';
        }, 7000);
    }
}