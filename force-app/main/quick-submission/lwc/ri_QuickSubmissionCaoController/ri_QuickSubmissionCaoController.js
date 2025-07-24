import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getRecords } from 'lightning/uiRecordApi';

// Account fields
import ACCOUNT_NAME_FIELD from '@salesforce/schema/Account.Name';
import ACCOUNT_EMAIL_FIELD from '@salesforce/schema/Account.VRNA__Email__c';
import ACCOUNT_PHONE_FIELD from '@salesforce/schema/Account.Phone';
import ACCOUNT_BILLING_STREET_FIELD from '@salesforce/schema/Account.BillingStreet';
import ACCOUNT_BILLING_CITY_FIELD from '@salesforce/schema/Account.BillingCity';
import ACCOUNT_BILLING_STATE_FIELD from '@salesforce/schema/Account.BillingState';
import ACCOUNT_BILLING_POSTAL_CODE_FIELD from '@salesforce/schema/Account.BillingPostalCode';

// Policy fields
import POLICY_ID_FIELD from '@salesforce/schema/VRNA__Policy__c.Id';
import POLICY_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.Name';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import POLICY_STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import POLICY_EFFECTIVE_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Effective_Date__c';
import POLICY_EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import POLICY_DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';

export default class RiQuickSubmissionCAOController extends LightningElement {
    @track selectedLOB = 'Personal';
    @track selectedAccountId = '';
    @track selectedPolicyId = '';
    @track isLoading = false;
    @track entryMode = 'existing';

    get lobOptions() {
        return [
            { label: 'Personal', value: 'Personal' },
            { label: 'Commercial', value: 'Commercial' }
        ];
    }

    get isPersonal() {
        return this.selectedLOB === 'Personal';
    }

    get isCommercial() {
        return this.selectedLOB === 'Commercial';
    }

    get hasAccountSelection() {
        return this.selectedAccountId && this.selectedPolicyId;
    }


    get accountFilters() {
        return {
            criteria: [
            {
                fieldPath: 'RecordType.Name',
                operator: 'like',
                value: 'Business%'
            },
            {
                fieldPath: 'RecordType.Name',
                operator: 'like',
                value: 'Individual%'
            }
        ]};
    }

    get entryModeOptions() {
        return [
            { label: 'Start with an existing account', value: 'existing' },
            { label: 'Add details manually', value: 'manual' }
        ];
    }

    get isAccountSelectionMode() {
        return this.entryMode === 'existing';
    }
    get isManualEntryMode() {
        return this.entryMode === 'manual';
    }

    handleEntryModeChange(event) {
        this.entryMode = event.detail.value;
    }

    handleAccountSelectionComplete(event) {
        // Handle completion from account selection flow
        // For now, just log
        // You can move the flow forward here
        // Example: this.dispatchEvent(new CustomEvent('stepcomplete', { detail: event.detail }));
        // eslint-disable-next-line no-console
        console.log('Account selection complete:', event.detail);
    }

    handleCaoFormComplete(event) {
        // Handle completion from manual entry flow
        // For now, just log
        // eslint-disable-next-line no-console
        console.log('CAO form complete:', event.detail);
    }

    // Wire service for account details
    @wire(getRecord, { 
        recordId: '$selectedAccountId', 
        fields: [ACCOUNT_NAME_FIELD, ACCOUNT_EMAIL_FIELD, ACCOUNT_PHONE_FIELD, 
                ACCOUNT_BILLING_STREET_FIELD, ACCOUNT_BILLING_CITY_FIELD, 
                ACCOUNT_BILLING_STATE_FIELD, ACCOUNT_BILLING_POSTAL_CODE_FIELD] 
    })
    accountRecord;

    // Wire service for policies
    @wire(getRecords, {
        records: '$policyRecordsRequest'
    })
    wiredPolicies;

    get policyRecordsRequest() {
        if (!this.selectedAccountId) {
            return null;
        }
        
        return {
            records: [{
                apiName: 'VRNA__Policy__c',
                fields: [
                    POLICY_ID_FIELD,
                    POLICY_NAME_FIELD,
                    POLICY_TYPE_FIELD,
                    POLICY_STATUS_FIELD,
                    POLICY_EFFECTIVE_DATE_FIELD,
                    POLICY_EXPIRATION_DATE_FIELD,
                    POLICY_NUMBER_FIELD,
                    POLICY_DEPARTMENT_FIELD
                ],
                where: {
                    conditions: [
                        {
                            field: 'VRNA__Account__c',
                            operator: 'eq',
                            value: this.selectedAccountId
                        },
                        {
                            field: 'RecordType.Name',
                            operator: 'notLike',
                            value: '%Written%'
                        }
                    ]
                },
                orderBy: {
                    field: 'VRNA__Effective_Date__c',
                    direction: 'desc'
                },
                limit: 50
            }]
        };
    }

    get accountDetails() {
        if (this.accountRecord.data) {
            return {
                name: getFieldValue(this.accountRecord.data, ACCOUNT_NAME_FIELD),
                email: getFieldValue(this.accountRecord.data, ACCOUNT_EMAIL_FIELD),
                phone: getFieldValue(this.accountRecord.data, ACCOUNT_PHONE_FIELD),
                street: getFieldValue(this.accountRecord.data, ACCOUNT_BILLING_STREET_FIELD),
                city: getFieldValue(this.accountRecord.data, ACCOUNT_BILLING_CITY_FIELD),
                state: getFieldValue(this.accountRecord.data, ACCOUNT_BILLING_STATE_FIELD),
                postalCode: getFieldValue(this.accountRecord.data, ACCOUNT_BILLING_POSTAL_CODE_FIELD)
            };
        }
        return null;
    }

    get accountPolicies() {
        if (this.wiredPolicies.data && this.wiredPolicies.data.records) {
            return this.wiredPolicies.data.records.map(record => ({
                id: record.fields.Id.value,
                name: record.fields.VRNA__Policy_Number__c?.value || record.fields.Name.value,
                policyType: record.fields.VRNA__Policy_Type__c?.value,
                status: record.fields.VRNA__Status__c?.value,
                effectiveDate: record.fields.VRNA__Effective_Date__c?.value,
                expirationDate: record.fields.VRNA__Expiration_Date__c?.value,
                department: record.fields.VRNA__Department__c?.value
            }));
        }
        return [];
    }

    get policyOptions() {
        return this.accountPolicies.map(policy => ({
            label: `${policy.name} - ${policy.policyType} (${policy.status})`,
            value: policy.id
        }));
    }

    handleAccountSelectionChange(event) {
        const { name, value } = event.target;
        
        if (name === 'selectedAccountId') {
            this.selectedAccountId = value;
            this.selectedPolicyId = '';
        }
    }

    handleLOBSelected(event) {
        this.selectedLOB = event.detail;
    }

    handlePolicySelected(event) {
        this.selectedPolicyId = event.detail;
    }

    handleSubmit(event) {
        event.preventDefault();
        
        if (this.validateForm()) {
            let formData = {};
            
            if (this.hasAccountSelection) {
                const selectedPolicy = this.accountPolicies.find(p => p.id === this.selectedPolicyId);
                formData = {
                    type: 'existing',
                    accountId: this.selectedAccountId,
                    policyId: this.selectedPolicyId,
                    accountDetails: this.accountDetails,
                    selectedPolicy: selectedPolicy
                };
            } else if (this.selectedLOB) {
                if (this.isPersonal) {
                    const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
                    if (personalForm) {
                        formData = {
                            type: 'new',
                            lob: this.selectedLOB,
                            ...personalForm.getFormData()
                        };
                    }
                } else if (this.isCommercial) {
                    const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
                    if (commercialForm) {
                        formData = {
                            type: 'new',
                            lob: this.selectedLOB,
                            ...commercialForm.getFormData()
                        };
                    }
                }
            }
            
            // Dispatch event with complete data
            this.dispatchEvent(new CustomEvent('caocomplete', {
                detail: {
                    isValid: true,
                    formData: formData
                }
            }));
        }
    }

    validateForm() {
        if (!this.hasAccountSelection && !this.hasLOBSelection) {
            this.showToast('Error', 'Please either select an existing account with a policy OR choose a Line of Business', 'error');
            return false;
        }

        if (this.hasAccountSelection) {
            if (!this.selectedAccountId) {
                this.showToast('Error', 'Please select an account', 'error');
                return false;
            }
            if (!this.selectedPolicyId) {
                this.showToast('Error', 'Please select a policy', 'error');
                return false;
            }
        } else if (this.hasLOBSelection) {
            if (!this.selectedLOB) {
                this.showToast('Error', 'Please select a Line of Business', 'error');
                return false;
            }

            // Validate form data using child component validation methods
            if (this.isPersonal) {
                const personalForm = this.template.querySelector('c-ri-_-quick-submission-personal-form');
                if (personalForm) {
                    if (!personalForm.validate()) {
                        return false;
                    }
                } else {
                    this.showToast('Error', 'Personal form component not found', 'error');
                    return false;
                }
            } else if (this.isCommercial) {
                const commercialForm = this.template.querySelector('c-ri-_-quick-submission-commercial-form');
                if (commercialForm) {
                    if (!commercialForm.validate()) {
                        return false;
                    }
                } else {
                    this.showToast('Error', 'Commercial form component not found', 'error');
                    return false;
                }
            }
        }

        return true;
    }

    getAccountData(acountData) {

        return {
            // VRNA__Account__c: this.selectedAccountId,
            // VRNA__Policy__c: this.selectedPolicyId,
            // VRNA__Department__c: this.selectedLOB

            // VRNA__First_Name__c: accountData.firstName,
            // VRNA__Last_Name__c: accountData.lastName,
            // VRNA__Email__c: accountData.email,
            // VRNA__Phone__c: accountData.phone,
            // VRNA__Mobile_Phone__c: accountData.mobilePhone,
            // VRNA__Referral_Source__c: accountData.leadSource,
            // VRNA__Street__c: accountData.street,
            // VRNA__City__c: accountData.city,
            // VRNA__State__c: accountData.state,
            // VRNA__Zip__c: accountData.postalCode,
            
            


        };
    }

    getPolicyData() {
        return this.selectedPolicyId;
    }
    showToast(title, message, variant) {
        const event = new CustomEvent('showtoast', {
            detail: {
                title: title,
                message: message,
                variant: variant
            }
        });
        this.dispatchEvent(event);
    }

    @api
    getFormData() {
        return {
            selectedLOB: this.selectedLOB,
            selectedAccountId: this.selectedAccountId,
            selectedPolicyId: this.selectedPolicyId
        };
    }
} 