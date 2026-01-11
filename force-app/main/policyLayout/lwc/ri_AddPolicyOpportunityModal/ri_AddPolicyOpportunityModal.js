import LightningModal from 'lightning/modal';
import { api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import getPolicyRecordTypeId from '@salesforce/apex/RI_QuickProposal.getPolicyRecordTypeId';
import createAccountOrPolicy from '@salesforce/apex/RI_QuickProposal.createAccountOrPolicy';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import ACCOUNT_RECORD_TYPE from '@salesforce/schema/Account.Record_Type_Initial__c';

export default class RiAddPolicyOpportunityModal extends LightningModal {
    @api accountId;
    @api recordId; // Policy ID if creating from policy page

    @track formData = {
        policyCoverage: '',
        effectiveDate: ''
    };
    @track formErrors = {};
    @track isLoading = false;
    @track errorMessage = '';
    errorMessageTimeout;
    @track policyCoverageOptions = [];
    @track policyRecordTypeId;
    @track department = '';

    connectedCallback() {
        this.resetForm();
    }

    resetForm() {
        this.errorMessage = '';
        if (this.errorMessageTimeout) {
            clearTimeout(this.errorMessageTimeout);
            this.errorMessageTimeout = null;
        }
        this.formData = {
            policyCoverage: '',
            effectiveDate: ''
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
    }

    get isSaveDisabled() {
        return !this.formData.policyCoverage || !this.formData.effectiveDate;
    }

    handleFieldChange(event) {
        const fieldName = event.target.name || event.target.dataset.field;
        const value = event.detail ? event.detail.value : event.target.value;
        
        if (fieldName === 'policyCoverage') {
            this.formData.policyCoverage = value;
        } else {
            this.formData[fieldName] = value;
        }
        
        // Clear error for this field when user changes value
        if (this.formErrors[fieldName]) {
            delete this.formErrors[fieldName];
        }
    }

    validateForm() {
        this.formErrors = {};
        let isValid = true;

        if (!this.formData.policyCoverage || (typeof this.formData.policyCoverage === 'string' && this.formData.policyCoverage.trim() === '')) {
            this.formErrors.policyCoverage = 'Policy coverage is required';
            isValid = false;
        }

        if (!this.formData.effectiveDate) {
            this.formErrors.effectiveDate = 'Effective date is required';
            isValid = false;
        }

        return isValid;
    }

    async handleSave() {
        if (!this.validateForm()) {
            return;
        }

        this.errorMessage = '';
        this.isLoading = true;
        try {
            const accountData = {
                AccountId: this.accountId,
                VRNA__Policy_Type__c: this.formData.policyCoverage,
                VRNA__Effective_Date__c: this.formData.effectiveDate,
                Creation_Source__c: 'PolicyQuickAdd'
            };

            const policyId = await createAccountOrPolicy({ accountData });
            
            this.showToast('Success', 'Policy created successfully', 'success');
            
            this.close({
                saved: true,
                policyId: policyId,
                accountId: this.accountId
            });
        } catch (error) {
            console.error('Error saving policy:', error);
            let errorMsg = 'Error creating policy';
            if (error.body?.message) {
                errorMsg = error.body.message;
            } else if (error.message) {
                errorMsg = error.message;
            } else if (error.body?.pageErrors && error.body.pageErrors.length > 0) {
                errorMsg = error.body.pageErrors[0].message;
            }
            
            this.errorMessage = errorMsg;
            this.scrollToError();
            this.clearErrorMessageAfterDelay();
        } finally {
            this.isLoading = false;
        }
    }

    handleClose() {
        if (this.errorMessageTimeout) {
            clearTimeout(this.errorMessageTimeout);
            this.errorMessageTimeout = null;
        }
        this.close();
    }

    disconnectedCallback() {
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
        if (this.errorMessageTimeout) {
            clearTimeout(this.errorMessageTimeout);
        }
        this.errorMessageTimeout = setTimeout(() => {
            this.errorMessage = '';
        }, 7000);
    }
}
