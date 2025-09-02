import { LightningElement, track, wire } from 'lwc';
import { getRecord } from "lightning/uiRecordApi";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import submitPolicyDetails from '@salesforce/apex/RI_QuickSubmissionService.submitPolicyDetails';
import getPoliciesByAccountId from '@salesforce/apex/RI_PolicySelector.getPoliciesByAccountId';


// Account field references
import ACCOUNT_NAME from '@salesforce/schema/Account.Name';
import ACCOUNT_EMAIL from '@salesforce/schema/Account.VRNA__Email__c';
import ACCOUNT_PHONE from '@salesforce/schema/Account.Phone';
import ACCOUNT_SHIPPING_STREET from '@salesforce/schema/Account.ShippingStreet';
import ACCOUNT_SHIPPING_CITY from '@salesforce/schema/Account.ShippingCity';
import ACCOUNT_SHIPPING_STATE from '@salesforce/schema/Account.ShippingState';
import ACCOUNT_SHIPPING_POSTAL_CODE from '@salesforce/schema/Account.ShippingPostalCode';
import ACCOUNT_SHIPPING_COUNTRY from '@salesforce/schema/Account.ShippingCountry';
import ACCOUNT_BILLING_STREET from '@salesforce/schema/Account.BillingStreet';
import ACCOUNT_BILLING_CITY from '@salesforce/schema/Account.BillingCity';
import ACCOUNT_BILLING_STATE from '@salesforce/schema/Account.BillingState';
import ACCOUNT_BILLING_POSTAL_CODE from '@salesforce/schema/Account.BillingPostalCode';

const COMMON_ACCOUNT_FIELDS = [
    ACCOUNT_NAME,
    ACCOUNT_EMAIL,
    ACCOUNT_PHONE,
    ACCOUNT_SHIPPING_STREET,
    ACCOUNT_SHIPPING_CITY,
    ACCOUNT_SHIPPING_STATE,
    ACCOUNT_SHIPPING_POSTAL_CODE,
    ACCOUNT_SHIPPING_COUNTRY,
    ACCOUNT_BILLING_STREET,
    ACCOUNT_BILLING_CITY,
    ACCOUNT_BILLING_STATE,
    ACCOUNT_BILLING_POSTAL_CODE
];

export default class RiAccountSelectionFlow extends NavigationMixin(LightningElement) {
    @track selectedAccountId = '';
    @track selectedPolicyId = '';
    @track selectedPolicy = null;
    @track policyFormKey = 0;
    @track selectedNaicsData = null;

    @track accountDetails = null;
    @track account = null;
    @track department = null;
    @track policies = [];
    @track isLoadingPolicies = false;

    @track isLoading = false;

    @track accountFilter = {
        criteria: [
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'like',
                value: '%Business%'
            },
            {
                fieldPath: 'RecordType.DeveloperName',
                operator: 'like',
                value: '%Individual%'
            }
        ],
        filterLogic: '1 OR 2'
    };

    @wire(getRecord, { recordId: "$selectedAccountId", fields: COMMON_ACCOUNT_FIELDS })
    wiredAccount({ data, error }) {
        if (data) {
            this.accountDetails = this.processAccountData(data);
        } else if (error) {
            console.error('Error fetching account:', error);
            this.accountDetails = null;
        } else if (!this.selectedAccountId) {
            // Clear account details when no account is selected
            this.accountDetails = null;
        }
    }

    @wire(getPoliciesByAccountId, { accountId: "$selectedAccountId" })
    wiredPolicies({ data, error }) {
        this.isLoadingPolicies = false;
        if (data) {
            // Filter policies to only show Prospective and Remarket record types
            this.policies = data
                .filter(policy => {
                    const recordTypeName = policy.RecordType?.Name || '';
                    const ccvPolicy = policy.CCV_Policy__c || false;
                    return (recordTypeName.startsWith('Prospective') || recordTypeName.startsWith('Remarket')) 
                           && ccvPolicy !== true;
                })
                .map(policy => ({
                    ...policy,
                    policyListItemClass: policy.Id === this.selectedPolicyId ? 'policy-list-item selected' : 'policy-list-item',
                    selectedIcon: policy.Id === this.selectedPolicyId ? 'utility:check' : 'utility:chevronright'
                }));
        } else if (error) {
            this.policies = [];
        } else if (!this.selectedAccountId) {
            // Clear policies when no account is selected
            this.policies = [];
        } else {
            this.policies = [];
        }
    }

    processAccountData(accountRecord) {
        try {
            const fields = accountRecord.fields || {};
            const recordTypeInfo = accountRecord.recordTypeInfo || {};

            const name = this.getFieldValue(fields, 'Name');
            const email = this.getFieldValue(fields, 'VRNA__Email__c');
            const phone = this.getFieldValue(fields, 'Phone');
            const accountType = recordTypeInfo.name || '';

            const street = this.getFieldValue(fields, 'BillingStreet');
            const city = this.getFieldValue(fields, 'BillingCity');
            const state = this.getFieldValue(fields, 'BillingState');
            const postalCode = this.getFieldValue(fields, 'BillingPostalCode');

            const address = this.formatUSAddress(street, city, state, postalCode);

            if (accountType.includes('Business')) {
                this.department = 'Commercial';
            } else if (accountType.includes('Individual')) {
                this.department = 'Personal';
            }

            return {
                name,
                email,
                phone,
                accountType,
                address,
                recordId: accountRecord.id
            };
        } catch (error) {
            console.error('Error processing account data:', error);
            return null;
        }
    }

    getFieldValue(fields, fieldName) {
        try {
            return fields[fieldName]?.value || '';
        } catch (error) {
            console.error(`Error getting field value for ${fieldName}:`, error);
            return '';
        }
    }


    formatUSAddress(street, city, state, postalCode) {
        try {
            const addressParts = [
                street?.trim(),
                city?.trim(),
                state?.trim(),
                postalCode?.trim()
            ].filter(part => part);

            return addressParts.length > 0 ? addressParts.join(', ') : 'Address not available';
        } catch (error) {
            console.error('Error formatting address:', error);
            return 'Address not available';
        }
    }

    handleAccountSelectionChange(event) {
        this.selectedAccountId = event.detail.recordId;
        
        // Clear account details and policy selection when account is removed
        if (!this.selectedAccountId) {
            this.accountDetails = null;
            this.selectedPolicyId = '';
            this.selectedPolicy = null;
            this.policies = [];
            this.department = null;
            this.policyFormKey++;
        } else {
            this.isLoadingPolicies = true;
        }
    }

    handlePolicyPillClick(event) {
        const policyId = event.currentTarget.dataset.policyId;
        if (policyId) {
            // If clicking the same policy, deselect it
            if (this.selectedPolicyId === policyId) {
                this.deselectPolicy();
            } else {
                this.selectedPolicyId = policyId;
                this.prefillPolicyForm();
            }
        }
    }

    prefillPolicyForm() {
        try {
            // Find the selected policy from the policies array
            const selectedPolicy = this.policies.find(policy => policy.Id === this.selectedPolicyId);
            
            if (!selectedPolicy) {
                this.showToast('Error', 'Selected policy not found.', 'error');
                return;
            }

            this.selectedPolicy = selectedPolicy;

            // Set existing NAICS data if available
            if (this.department === 'Commercial' && selectedPolicy.VRNA__Account__r?.Business_NAICS_Code__r) {
                const account = selectedPolicy.VRNA__Account__r;
                this.selectedNaicsData = {
                    naicsCode: account.Business_NAICS_Code__r.NAICS_Code__c,
                    description: account.Business_NAICS_Code__r.NAICS_Description__c,
                    sicCode: account.Business_NAICS_Code__r.NAICS_SIC__c,
                    nationalIndustryTitle: account.Business_NAICS_Code__r.Industry_Title__c
                };
            } else {
                this.selectedNaicsData = null;
            }

            // Update the policies array to reflect the selection
            this.policies = this.policies.map(policy => ({
                ...policy,
                policyListItemClass: policy.Id === this.selectedPolicyId ? 'policy-list-item selected' : 'policy-list-item',
                selectedIcon: policy.Id === this.selectedPolicyId ? 'utility:check' : 'utility:chevronright'
            }));

            // Force re-render of policy form
            this.policyFormKey++;

        } catch (error) {
            console.error('Error pre-filling policy form:', error);
            this.showToast('Error', 'Failed to pre-fill policy form: ' + (error.body?.message || error.message), 'error');
        }
    }



    deselectPolicy() {
        try {
            // Clear the selected policy
            this.selectedPolicyId = '';
            this.selectedPolicy = null;
            this.selectedNaicsData = null;

            // Update the policies array to remove selection
            this.policies = this.policies.map(policy => ({
                ...policy,
                policyListItemClass: 'policy-list-item',
                selectedIcon: 'utility:chevronright'
            }));

            // Force re-render of policy form
            this.policyFormKey++;

        } catch (error) {
            console.error('Error deselecting policy:', error);
            this.showToast('Error', 'Failed to deselect policy: ' + (error.body?.message || error.message), 'error');
        }
    }

    handlePolicySelected(event) {
        this.selectedPolicyId = event.detail.value;
    }

    async handleSubmit(event) {
        event.preventDefault();

        try {
            // Validate form before submission
            if (!this.validateForm()) {
                return;
            }

            // Get the policy form data including NAICS updates
            const policyData = this.getUpdatedPolicyData();
            if (!policyData) {
                return; // Error message already shown by validateForm
            }

            this.isLoading = true;

            // Add policyId to policyData if there's a selected policy
            if (this.selectedPolicy) {
                policyData.policyId = this.selectedPolicy.Id;
            }

            // Call submitPolicyDetails (creates new policy or updates existing one)
            const result = await submitPolicyDetails({
                policyDetails: policyData,
                accountId: this.selectedAccountId,
                department: this.department
            });

            // Dispatch the event with the result
            this.dispatchEvent(new CustomEvent('accountselectioncomplete', {
                detail: {
                    account: result.account,
                    policy: result.policy
                }
            }));
        } catch (error) {
            console.error('Error submitting policy details:', error);
            this.showToast('Error', 'Failed to submit policy details: ' + (error.body?.message || error.message), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    get emailLink() {
        return this.accountDetails?.email ? `mailto:${this.accountDetails.email}` : '';
    }

    get phoneLink() {
        return this.accountDetails?.phone ? `tel:${this.accountDetails.phone}` : '';
    }

    get submitButtonText() {
        return this.selectedPolicy ? 'Continue' : 'Create Policy';
    }

    get isCommercialAccount() {
        return this.department === 'Commercial';
    }

    get existingNaicsData() {
        if (this.selectedPolicy && this.department === 'Commercial') {
            const account = this.selectedPolicy.VRNA__Account__r;
            if (account?.Business_NAICS_Code__r) {
                return {
                    naicsCode: account.Business_NAICS_Code__r.NAICS_Code__c,
                    description: account.Business_NAICS_Code__r.NAICS_Description__c,
                    sicCode: account.Business_NAICS_Code__r.NAICS_SIC__c,
                    nationalIndustryTitle: account.Business_NAICS_Code__r.Industry_Title__c
                };
            }
        }
        return null;
    }


    getPolicyData() {
        const policyFormElement = this.getPolicyFormElement();
        if (!policyFormElement) {
            console.error('Policy form element not found');
            return null;
        }

        const isValid = policyFormElement.validate();
        if (!isValid) {
            console.error('Policy form validation failed');
            return null;
        }

        const policyData = policyFormElement.getFormData();
        if (!policyData) {
            console.error('Policy form getFormData returned null');
            return null;
        }
        return { ...policyData };
    }

    getPolicyFormElement() {
        let policyFormElement = this.template.querySelector('c-ri-_-quick-submission-policy-form');

        if (!policyFormElement) {
            policyFormElement = this.template.querySelector('[data-id="policyForm"]');
        }

        return policyFormElement;
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }

    // NAICS Input Event Handlers
    handleNaicsSelected(event) {
        const { detail } = event;
        this.selectedNaicsData = detail;
    }

    handleNaicsCleared(event) {
        event.preventDefault();
        this.selectedNaicsData = null;
    }

    // Get updated policy data including NAICS changes
    getUpdatedPolicyData() {
        const policyData = this.getPolicyData();
        if (!policyData) {
            return null;
        }

        // For commercial accounts, NAICS is mandatory
        if (this.department === 'Commercial' && !this.selectedNaicsData) {
            this.showToast('Error', 'NAICS Code is required for Commercial policies', 'error');
            return null;
        }

        // Add NAICS information to policy data for submission
        if (this.selectedNaicsData) {
            policyData.naicsData = {
                naicsCode: this.selectedNaicsData.naicsCode,
                naicsDescription: this.selectedNaicsData.description,
                sicCode: this.selectedNaicsData.sicCode,
                industryTitle: this.selectedNaicsData.nationalIndustryTitle
            };
        }

        return policyData;
    }

    // Validate form before submission
    validateForm() {
        // Check if account is selected
        if (!this.selectedAccountId) {
            this.showToast('Error', 'Please select an account', 'error');
            return false;
        }

        // Check if policy form is valid
        const policyFormElement = this.getPolicyFormElement();
        if (!policyFormElement || !policyFormElement.validate()) {
            this.showToast('Error', 'Please fill out all required policy fields', 'error');
            return false;
        }

        // For commercial accounts, NAICS is mandatory
        if (this.department === 'Commercial' && !this.selectedNaicsData) {
            this.showToast('Error', 'NAICS Code is required for Commercial accounts', 'error');
            return false;
        }

        return true;
    }
}