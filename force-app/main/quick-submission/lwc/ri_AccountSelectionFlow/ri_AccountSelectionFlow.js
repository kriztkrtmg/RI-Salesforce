import { LightningElement, track, wire, api } from 'lwc';
import { getRecord } from "lightning/uiRecordApi";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import submitPolicyDetails from '@salesforce/apex/RI_QuickSubmissionService.submitPolicyDetails';
import getPoliciesByAccountId from '@salesforce/apex/RI_PolicyLookupController.getPoliciesByAccountId';
import updateAccountNaics from '@salesforce/apex/RI_NaicsLookupController.updateAccountNaics';
import getAccountAndPolicyForSubmission from '@salesforce/apex/RI_QuickSubmissionService.getAccountAndPolicyForSubmission';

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
import ACCOUNT_NAICS_CODE from '@salesforce/schema/Account.Business_NAICS_Code__c';
import ACCOUNT_NAICS_CODE_REF from '@salesforce/schema/Account.Business_NAICS_Code__r.NAICS_Code__c';
import ACCOUNT_NAICS_DESCRIPTION from '@salesforce/schema/Account.Business_NAICS_Code__r.NAICS_Description__c';
import ACCOUNT_NAICS_SIC from '@salesforce/schema/Account.Business_NAICS_Code__r.NAICS_SIC__c';
import ACCOUNT_NAICS_INDUSTRY_TITLE from '@salesforce/schema/Account.Business_NAICS_Code__r.Industry_Title__c';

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
    ACCOUNT_BILLING_POSTAL_CODE,
    ACCOUNT_NAICS_CODE,
    ACCOUNT_NAICS_CODE_REF,
    ACCOUNT_NAICS_DESCRIPTION,
    ACCOUNT_NAICS_SIC,
    ACCOUNT_NAICS_INDUSTRY_TITLE
];

export default class RiAccountSelectionFlow extends NavigationMixin(LightningElement) {
    @track selectedAccountId;
    @track selectedPolicyId;
    
    // Private property for preselected account ID
    _preselectedAccountId;
    
    // Preselected account support
    @api 
    get preselectedAccountId() {
        return this._preselectedAccountId;
    }
    set preselectedAccountId(value) {
        this._preselectedAccountId = value;
        if (value) {
            this.selectedAccountId = value;
        }
    }
    
    @api preselectedAccount;
    
    // Preselected policy support
    @api preselectedPolicyId;
    @api preservedPolicyFormData;
    @api isReadOnlyMode = false;
    @api isInModal = false;
    
    get bottomNavigationClass() {
        return this.isInModal ? 'bottom-navigation in-modal' : 'bottom-navigation';
    }
    @track selectedPolicy = null;
    
    // Selected policy message tracking
    @track showSelectedPolicyMessage = false;
    @track policyFormKey = 0;
    @track selectedNaicsData = null;
    @track existingNaicsData = null; // Store existing NAICS data
    @track showPolicyForm = false; // Track whether to show the policy form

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
            this.account = data; // Store the full account record
            
            // Check if data has the expected structure before processing
            if (data.fields && data.id) {
                this.accountDetails = this.processAccountData(data);
                try {
                    this.setExistingNaicsData(data); // Set existing NAICS data
                } catch (naicsError) {
                    console.error('Error setting NAICS data:', naicsError);
                    this.existingNaicsData = null;
                }
            } else {
                console.warn('Account data does not have expected structure:', data);
                this.accountDetails = null;
                this.existingNaicsData = null;
            }
        } else if (error) {
            console.error('Error fetching account:', error);
            this.account = null;
            this.accountDetails = null;
            this.existingNaicsData = null;
        } else if (!this.selectedAccountId) {
            // Clear account details when no account is selected
            this.account = null;
            this.accountDetails = null;
            this.existingNaicsData = null;
        }
    }

    @wire(getPoliciesByAccountId, { accountId: "$selectedAccountId" })
    wiredPolicies({ data, error }) {
        this.isLoadingPolicies = false;
        if (data) {
            // Filter policies to only show Prospective and Remarket record types, excluding Not Written (Not Sold) status
            const filteredPolicies = data.filter(policy => {
                // Add null check for policy object
                if (!policy || !policy.RecordType) {
                    console.warn('Invalid policy object found:', policy);
                    return false;
                }
                const recordTypeName = policy.RecordType?.Name || '';
                const ccvPolicy = policy.CCV_Policy__c || false;
                const policyStatus = policy.VRNA__Status__c || '';
                
                return (recordTypeName.startsWith('Prospective') || recordTypeName.startsWith('Remarket')) 
                       && !recordTypeName.includes('LOB')
                       && ccvPolicy !== true
                       && policyStatus !== 'Not Written (Not Sold)';
            });
            
            // Sort policies alphabetically by name
            const sortedPolicies = filteredPolicies.sort((a, b) => {
                const nameA = (a?.Name || '').toLowerCase();
                const nameB = (b?.Name || '').toLowerCase();
                return nameA.localeCompare(nameB);
            });
            
            this.policies = sortedPolicies.map(policy => ({
                ...policy,
                policyListItemClass: policy.Id === this.selectedPolicyId ? 'policy-list-item selected' : 'policy-list-item',
                selectedIcon: policy.Id === this.selectedPolicyId ? 'utility:check' : 'utility:chevronright'
            }));
            
            // Auto-select preselected policy if provided
            if (this.preselectedPolicyId && this.preselectedPolicyId !== null && this.preselectedPolicyId !== undefined && !this.selectedPolicyId) {
                const preselectedPolicy = this.policies.find(policy => policy && policy.Id === this.preselectedPolicyId);
                if (preselectedPolicy) {
                    this.selectedPolicyId = this.preselectedPolicyId;
                    this.prefillPolicyForm();
                }
            }
            
            // Auto-select newly created policy if it exists in the list
            if (this.selectedPolicyId && this.selectedPolicy && this.selectedPolicy !== null && this.selectedPolicy !== undefined && 
                !this.policies.find(policy => policy && policy.Id === this.selectedPolicyId)) {
                // The selected policy is not in the current list, so it was just created
                // Add it to the list and mark it as selected
                const newPolicy = {
                    ...this.selectedPolicy,
                    policyListItemClass: 'policy-list-item selected',
                    selectedIcon: 'utility:check'
                };
                this.policies = [newPolicy, ...this.policies];
            }
        } else if (error) {
            this.policies = [];
        } else if (!this.selectedAccountId) {
            // Clear policies when no account is selected
            this.policies = [];
        } else {
            this.policies = [];
        }
    }

    connectedCallback() {
        // If a preselected account is provided, automatically select it
        if (this.preselectedAccountId && this.preselectedAccountId !== null && this.preselectedAccountId !== undefined) {
            this.selectedAccountId = this.preselectedAccountId;
        }
        
        // If in read-only mode with preselected policy, fetch and select that policy
        if (this.isReadOnlyMode && this.preselectedPolicyId) {
            this.initializeReadOnlyPolicy();
        }
    }
    
    async initializeReadOnlyPolicy() {
        try {
            // If preserved policy form data is available, use it
            if (this.preservedPolicyFormData && this.preservedPolicyFormData.Id === this.preselectedPolicyId) {
                this.selectedPolicyId = this.preservedPolicyFormData.Id;
                this.selectedPolicy = this.preservedPolicyFormData;
                this.showPolicyForm = true;
                this.showSelectedPolicyMessage = true;
                
                // Set department from policy
                if (this.preservedPolicyFormData.VRNA__Department__c) {
                    this.department = this.preservedPolicyFormData.VRNA__Department__c;
                }
                
                // Force re-render of policy form
                this.policyFormKey++;
                return;
            }
            
            // Otherwise, fetch policy using Apex method
            const result = await getAccountAndPolicyForSubmission({ 
                accountId: this.preselectedAccountId, 
                policyId: this.preselectedPolicyId 
            });
            
            if (result && result.policy) {
                this.selectedPolicyId = result.policy.Id;
                this.selectedPolicy = result.policy;
                this.showPolicyForm = true;
                this.showSelectedPolicyMessage = true;
                
                // Set department from policy
                if (result.policy.VRNA__Department__c) {
                    this.department = result.policy.VRNA__Department__c;
                }
                
                // Force re-render of policy form
                this.policyFormKey++;
            }
        } catch (error) {
            console.error('Error initializing read-only policy:', error);
        }
    }

    renderedCallback() {
        // Check if we need to restore preserved policy form data
        if (this.preservedPolicyFormData && this.preservedPolicyFormData !== null && this.preservedPolicyFormData !== undefined &&
            this.preselectedPolicyId && this.preselectedPolicyId !== null && this.preselectedPolicyId !== undefined) {
            // Use setTimeout to ensure the component is fully rendered
            setTimeout(() => {
                this.restorePreservedPolicyFormData();
            }, 0);
        }
    }

    processAccountData(accountRecord) {
        try {
            // Add null/undefined checks
            if (!accountRecord) {
                console.warn('processAccountData: accountRecord is null or undefined');
                return null;
            }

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
            if (!fields || !fieldName) {
                console.warn(`getFieldValue: fields or fieldName is null/undefined. fields:`, fields, 'fieldName:', fieldName);
                return '';
            }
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
            this.account = null;
            this.accountDetails = null;
            this.selectedPolicyId = '';
            this.selectedPolicy = null;
            this.policies = [];
            this.department = null;
            this.existingNaicsData = null;
            this.showPolicyForm = false; // Reset form visibility flag
            this.showSelectedPolicyMessage = false; // Reset policy message
            this.policyFormKey++;
            
            // Dispatch event to parent when account is deselected
            this.dispatchEvent(new CustomEvent('accountdeselected', {
                detail: {
                    selectedAccountId: null,
                    account: null
                }
            }));
        } else {
            this.isLoadingPolicies = true;
            
            // Clear duplicate info when account is selected
            this.clearDuplicateInfo();
            
            // Dispatch event to parent when account is selected
            this.dispatchEvent(new CustomEvent('accountselected', {
                detail: {
                    selectedAccountId: this.selectedAccountId,
                    account: this.account
                }
            }));
        }
    }

    handlePolicyPillClick(event) {
        const policyId = event.currentTarget.dataset.policyId;
        if (policyId) {
            // If clicking the same policy, deselect it
            if (this.selectedPolicyId === policyId) {
                this.deselectPolicy();
                this.showSelectedPolicyMessage = false;
            } else {
                this.selectedPolicyId = policyId;
                this.prefillPolicyForm();
                // Show selected policy message after selecting a policy
                this.showSelectedPolicyMessage = true;
            }
        }
    }

    handleCreatePolicyClick() {
        // Clear any selected policy to show empty form for new policy creation
        this.selectedPolicyId = '';
        this.selectedPolicy = null;
        this.showSelectedPolicyMessage = false;
        
        // Set flag to show the policy form
        this.showPolicyForm = true;
        
        // Update the policies array to remove any selection
        this.policies = this.policies.map(policy => ({
            ...policy,
            policyListItemClass: 'policy-list-item',
            selectedIcon: 'utility:chevronright'
        }));
        
        // Force re-render of policy form to show empty form
        this.policyFormKey++;
        
        // Scroll to the policy form
        this.scrollToPolicyForm();
    }

    prefillPolicyForm() {
        try {
            // Find the selected policy from the policies array
            const selectedPolicy = this.policies.find(policy => policy && policy.Id === this.selectedPolicyId);

            if (!selectedPolicy || selectedPolicy === null || selectedPolicy === undefined) {
                this.dispatchEvent(new CustomEvent('showerror', {
                    bubbles: true,
                    composed: true,
                    detail: { title: 'Error', message: 'Selected policy not found.' }
                }));
                return;
            }

            this.selectedPolicy = selectedPolicy;
            
            // Set flag to show the policy form when a policy is selected
            this.showPolicyForm = true;

            // Set existing NAICS data if available
            if (this.department === 'Commercial' && selectedPolicy && selectedPolicy.VRNA__Account__r && 
                selectedPolicy.VRNA__Account__r.Business_NAICS_Code__r) {
                const account = selectedPolicy.VRNA__Account__r;
                this.selectedNaicsData = {
                    naicsCode: account.Business_NAICS_Code__r.NAICS_Code__c || '',
                    description: account.Business_NAICS_Code__r.NAICS_Description__c || '',
                    sicCode: account.Business_NAICS_Code__r.NAICS_SIC__c || '',
                    nationalIndustryTitle: account.Business_NAICS_Code__r.Industry_Title__c || ''
                };
            } else {
                this.selectedNaicsData = null;
            }

            // Move selected policy to the top and update the policies array
            const selectedPolicyIndex = this.policies.findIndex(policy => policy && policy.Id === this.selectedPolicyId);
            if (selectedPolicyIndex > -1) {
                // Remove selected policy from its current position
                const selectedPolicy = this.policies.splice(selectedPolicyIndex, 1)[0];
                // Add it to the beginning of the array
                this.policies.unshift(selectedPolicy);
            }
            
            // Update the policies array to reflect the selection styling
            this.policies = this.policies.map(policy => ({
                ...policy,
                policyListItemClass: policy.Id === this.selectedPolicyId ? 'policy-list-item selected' : 'policy-list-item',
                selectedIcon: policy.Id === this.selectedPolicyId ? 'utility:check' : 'utility:chevronright'
            }));

            // Force re-render of policy form
            this.policyFormKey++;
            
            // Scroll to the policy form
            this.scrollToPolicyForm();

        } catch (error) {
            console.error('Error pre-filling policy form:', error);
            const errorMessage = this.extractErrorMessage(error);
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title: 'Error', message: 'Failed to pre-fill policy form: ' + errorMessage }
            }));
        }
    }

    // Method to restore preserved policy form data
    restorePreservedPolicyFormData() {
        if (this.preservedPolicyFormData && this.preservedPolicyFormData !== null && this.preservedPolicyFormData !== undefined &&
            this.preservedPolicyFormData.Id && this.preselectedPolicyId && 
            this.preservedPolicyFormData.Id === this.preselectedPolicyId) {
            // Use the preserved policy data as the selected policy
            this.selectedPolicy = this.preservedPolicyFormData;
            this.selectedPolicyId = this.preservedPolicyFormData.Id;
            
            // Show selected policy message
            this.showSelectedPolicyMessage = true;
            
            // Check if the policy exists in the current list
            const existingPolicy = this.policies.find(policy => policy.Id === this.selectedPolicyId);
            if (existingPolicy) {
                // Update the policies array to reflect the selection
                this.policies = this.policies.map(policy => ({
                    ...policy,
                    policyListItemClass: policy.Id === this.selectedPolicyId ? 'policy-list-item selected' : 'policy-list-item',
                    selectedIcon: policy.Id === this.selectedPolicyId ? 'utility:check' : 'utility:chevronright'
                }));
            } else {
                // Policy doesn't exist in the list (newly created), add it to the list
                if (this.preservedPolicyFormData && this.preservedPolicyFormData !== null && this.preservedPolicyFormData !== undefined) {
                    const newPolicy = {
                        ...this.preservedPolicyFormData,
                        policyListItemClass: 'policy-list-item selected',
                        selectedIcon: 'utility:check'
                    };
                    this.policies = [newPolicy, ...this.policies];
                }
            }

            // Force re-render of policy form with preserved data
            this.policyFormKey++;
            
            // Clear the preserved data after restoration to prevent re-restoration
            this.preservedPolicyFormData = null;
            
        }
    }



    deselectPolicy() {
        try {
            // Clear the selected policy
            this.selectedPolicyId = '';
            this.selectedPolicy = null;
            this.selectedNaicsData = null;
            this.showSelectedPolicyMessage = false;
            
            // Hide the policy form when deselecting (only show if no policies exist)
            this.showPolicyForm = this.policies.length === 0;

            // Restore original alphabetical order and remove selection styling
            this.policies = this.policies.map(policy => ({
                ...policy,
                policyListItemClass: 'policy-list-item',
                selectedIcon: 'utility:chevronright'
            }));
            
            // Sort policies back to alphabetical order
            this.policies.sort((a, b) => {
                const nameA = (a?.Name || '').toLowerCase();
                const nameB = (b?.Name || '').toLowerCase();
                return nameA.localeCompare(nameB);
            });

            // Force re-render of policy form
            this.policyFormKey++;

        } catch (error) {
            console.error('Error deselecting policy:', error);
            const errorMessage = this.extractErrorMessage(error);
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title: 'Error', message: 'Failed to deselect policy: ' + errorMessage }
            }));
        }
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

            // Update the account with NAICS lookup if available and changed
            if (this.selectedNaicsData && this.selectedAccountId) {
                try {
                    // Check if NAICS lookup has changed from existing data
                    const existingNaics = this.existingNaicsData;
                    const hasNaicsChanged = !existingNaics ||
                        existingNaics.naicsCode !== this.selectedNaicsData.naicsCode;

                    if (hasNaicsChanged) {
                        // Use the proper NAICS update method
                        const naicsRequest = {
                            recordId: this.selectedAccountId,
                            naicsCode: this.selectedNaicsData.naicsCode,
                            naicsDescription: this.selectedNaicsData.description,
                            sicCode: this.selectedNaicsData.sicCode || null,
                            nationalIndustryTitle: this.selectedNaicsData.nationalIndustryTitle || null
                        };

                        try {
                            await updateAccountNaics({ request: naicsRequest });
                        } catch (updateError) {
                            console.error('Error updating account with NAICS:', updateError);
                            throw updateError; // Re-throw to be caught by outer try-catch
                        }
                        
                        // Update the existing NAICS data to reflect the change
                        this.existingNaicsData = {
                            naicsCode: this.selectedNaicsData.naicsCode,
                            description: this.selectedNaicsData.description,
                            sicCode: this.selectedNaicsData.sicCode || '',
                            nationalIndustryTitle: this.selectedNaicsData.nationalIndustryTitle || ''
                        };
                    } else {
                        console.log('NAICS lookup unchanged, skipping update');
                    }
                } catch (naicsError) {
                    console.warn('Failed to update account with NAICS lookup:', naicsError);
                    this.showToast('Warning', 'Policy created but NAICS update failed: ' + (naicsError.body?.message || naicsError.message), 'warning');
                    // Continue with the flow even if NAICS update fails
                }
            }

            // If a new policy was created (not updating existing), refresh the policy list
            if (!this.selectedPolicyId && result.policy) {
                // Auto-select the newly created policy
                this.selectedPolicyId = result.policy.Id;
                this.selectedPolicy = result.policy;
                this.showSelectedPolicyMessage = true;
                // Reset the showPolicyForm flag since we now have a selected policy
                this.showPolicyForm = false;
                
                // Add the newly created policy to the policies list
                const newPolicy = {
                    ...result.policy,
                    policyListItemClass: 'policy-list-item selected',
                    selectedIcon: 'utility:check'
                };
                this.policies = [newPolicy, ...this.policies];
                
                // Force re-render of policy form
                this.policyFormKey++;
            }

            // Dispatch the event with the result
            this.dispatchEvent(new CustomEvent('accountselectioncomplete', {
                detail: {
                    account: result.account,
                    policy: result.policy
                }
            }));
        } catch (error) {
            console.error('Error submitting policy details:', error);
            const errorMessage = this.extractErrorMessage(error);
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title: 'Error', message: errorMessage }
            }));
        } finally {
            this.isLoading = false;
        }
    }

    handleCancel() {
        // Dispatch cancel event to parent component
        this.dispatchEvent(new CustomEvent('cancel'));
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

    get selectedPolicyMessage() {
        return this.isReadOnlyMode
            ? 'Policy details have been prefilled. You can update them in the policy section if needed.'
            : 'Policy details have been prefilled from the selected policy. You can update them in the policy section if needed.';
    }

    get shouldShowPolicyForm() {
        return (this.selectedPolicy && this.selectedPolicyId) || this.showPolicyForm || this.policies.length === 0;
    }

    setExistingNaicsData(accountRecord) {
        try {
            if (this.department === 'Commercial' && accountRecord) {
                const account = accountRecord;

                // Access NAICS data from the correct nested path
                // const naicsCodeId = account.fields?.Business_NAICS_Code__c?.value;
                const naicsFields = account.fields?.Business_NAICS_Code__r?.value?.fields;


                if (naicsFields) {
                    const naicsCode = naicsFields.NAICS_Code__c?.value;
                    const naicsDescription = naicsFields.NAICS_Description__c?.value;
                    const naicsSic = naicsFields.NAICS_SIC__c?.value;
                    const naicsIndustryTitle = naicsFields.Industry_Title__c?.value;


                    if (naicsCode || naicsDescription) {
                        this.existingNaicsData = {
                            naicsCode: naicsCode || '',
                            description: naicsDescription || '',
                            sicCode: naicsSic || '',
                            nationalIndustryTitle: naicsIndustryTitle || ''
                        };
                        return;
                    }
                }
            }

            this.existingNaicsData = null;
        } catch (error) {
            console.error('Error setting existing NAICS data:', error);
            this.existingNaicsData = null;
        }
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
        return 'Failed to submit. Please try again.';
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }

    scrollToPolicyForm() {
        // Use setTimeout to ensure the DOM is updated before scrolling
        setTimeout(() => {
            const policyFormElement = this.template.querySelector('c-ri-_-quick-submission-policy-form');
            if (policyFormElement) {
                policyFormElement.scrollIntoView({ 
                    behavior: 'smooth', 
                    block: 'start',
                    inline: 'nearest'
                });
            }
        }, 100);
    }

    // NAICS Input Event Handlers
    handleNaicsSelected(event) {
        const { detail } = event;
        // Map the data structure from ri_NAICSInput component
        this.selectedNaicsData = {
            naicsCode: detail.naicsCode,
            description: detail.description,
            sicCode: detail.sicCode || null,
            nationalIndustryTitle: detail.nationalIndustryTitle || null
        };
    }

    handleNaicsCleared(event) {
        event.preventDefault();
        this.selectedNaicsData = null;
    }

    // Get updated policy data
    getUpdatedPolicyData() {
        const policyData = this.getPolicyData();
        if (!policyData) {
            return null;
        }

        // If continuing with an existing policy, merge existing policy data with form data
        if (this.selectedPolicy) {
            // Preserve existing policy fields that might not be in the form
            policyData.agencyCode = this.selectedPolicy.VRNA__Agency_Code__c || policyData.agencyCode;
            policyData.billingType = this.selectedPolicy.VRNA__Billing_Type__c || policyData.billingType;
            policyData.billingFrequency = this.selectedPolicy.VRNA__Billing_Frequency__c || policyData.billingFrequency;
            policyData.paymentMethod = this.selectedPolicy.Payment_Type__c || policyData.paymentMethod;
            policyData.payMode = this.selectedPolicy.Pay_Mode__c || policyData.payMode;
            policyData.billedViaBroker = this.selectedPolicy.Billed_Via_Broker__c || policyData.billedViaBroker;
            policyData.billingCompany = this.selectedPolicy.VRNA__Billing_Company__c || policyData.billingCompany;
            policyData.issuingCarrier = this.selectedPolicy.VRNA__Issuing_Carrier__c || policyData.carrier;
        }

        // For commercial accounts, NAICS is mandatory
        if (this.department === 'Commercial' && !this.selectedNaicsData && !this.existingNaicsData) {
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title: 'Validation Error', message: 'NAICS Code is required for Commercial policies' }
            }));
            return null;
        }

        // Note: NAICS data is updated to the account separately, not included in policy data
        return policyData;
    }

    // Validate form before submission
    validateForm() {
        // Check if account is selected
        if (!this.selectedAccountId) {
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title: 'Validation Error', message: 'Please select an account' }
            }));
            return false;
        }

        // Check if account form is valid (for new account creation)
        const caoController = this.template.querySelector('c-ri-_-quick-submission-cao-controller');
        if (caoController && typeof caoController.validateAccountForm === 'function') {
            const isAccountFormValid = caoController.validateAccountForm();
            if (!isAccountFormValid) {
                // Error messages are already shown by the form validation
                return false;
            }
        }

        // Check if policy form is valid
        const policyFormElement = this.getPolicyFormElement();
        if (!policyFormElement || !policyFormElement.validate()) {
            // Field-level validation errors are already displayed, no need for toast
            return false;
        }

        // For commercial accounts, NAICS is mandatory
        if (this.department === 'Commercial' && !this.selectedNaicsData && !this.existingNaicsData) {
            this.dispatchEvent(new CustomEvent('showerror', {
                bubbles: true,
                composed: true,
                detail: { title: 'Validation Error', message: 'NAICS Code is required for Commercial accounts' }
            }));
            return false;
        }

        return true;
    }

    // Method to clear duplicate info when account is selected
    clearDuplicateInfo() {
        // Dispatch event to parent to clear duplicate info
        this.dispatchEvent(new CustomEvent('clearduplicateinfo', {
            detail: {
                hasDuplicate: false,
                duplicateAccount: null,
                duplicatePolicies: []
            }
        }));
    }

    handleBackClick() {
        // Clear all data when going back
        this.selectedAccountId = null;
        this.selectedAccount = null;
        this.account = null;
        this.accountDetails = null;
        this.selectedPolicyId = '';
        this.selectedPolicy = null;
        this.policies = [];
        this.department = null;
        this.existingNaicsData = null;
        this.showPolicyForm = false; // Reset form visibility flag
        this.showSelectedPolicyMessage = false; // Reset policy message
        this.policyFormKey++;
        
        // Clear the record picker selection
        setTimeout(() => {
            const recordPicker = this.template.querySelector('lightning-record-picker');
            if (recordPicker) {
                recordPicker.clearSelection();
            }
        }, 0);
        
        // Dispatch back click event to parent
        this.dispatchEvent(new CustomEvent('backclick', {
            detail: {}
        }));
    }

}