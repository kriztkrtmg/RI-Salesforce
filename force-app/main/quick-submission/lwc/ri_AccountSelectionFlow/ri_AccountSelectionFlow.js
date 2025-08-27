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
            this.account = this.transformAccountData(data);
        } else if (error) {
            console.error('Error fetching account:', error);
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
                    return recordTypeName.startsWith('Prospective') || recordTypeName.startsWith('Remarket');
                });
        } else if (error) {
            console.error('Error fetching policies:', error);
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

    transformAccountData(accountRecord) {
        try {
            const fields = accountRecord.fields || {};
            const transformedAccount = {
                Id: accountRecord.id,
                Name: this.getFieldValue(fields, 'Name'),
                VRNA__Email__c: this.getFieldValue(fields, 'VRNA__Email__c'),
                Phone: this.getFieldValue(fields, 'Phone'),
                BillingStreet: this.getFieldValue(fields, 'BillingStreet'),
                BillingCity: this.getFieldValue(fields, 'BillingCity'),
                BillingState: this.getFieldValue(fields, 'BillingState'),
                BillingPostalCode: this.getFieldValue(fields, 'BillingPostalCode'),
                ShippingStreet: this.getFieldValue(fields, 'ShippingStreet'),
                ShippingCity: this.getFieldValue(fields, 'ShippingCity'),
                ShippingState: this.getFieldValue(fields, 'ShippingState'),
                ShippingPostalCode: this.getFieldValue(fields, 'ShippingPostalCode'),
                ShippingCountry: this.getFieldValue(fields, 'ShippingCountry'),
                RecordTypeId: accountRecord.recordTypeId,
                RecordType: {
                    Name: accountRecord.recordTypeInfo?.name || '',
                    DeveloperName: accountRecord.recordTypeInfo?.recordTypeId || ''
                }
            };
            return transformedAccount;
        } catch (error) {
            console.error('Error transforming account data:', error);
            return null;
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
        this.isLoadingPolicies = true;
    }

    handlePolicyPillClick(event) {
        const policyId = event.currentTarget.dataset.policyId;
        if (policyId) {
            this.selectedPolicyId = policyId;
            this.handleSubmitFromPolicySelection();
        }
    }

    async handleSubmitFromPolicySelection() {
        try {
            this.isLoading = true;
            
            // Find the selected policy from the policies array
            const selectedPolicy = this.policies.find(policy => policy.Id === this.selectedPolicyId);
            
            if (!selectedPolicy) {
                this.showToast('Error', 'Selected policy not found.', 'error');
                return;
            }

            // Get the account details from the account selector
            const accountDetails = this.account;

            console.log('accountDetails', accountDetails);
            
            if (!accountDetails) {
                this.showToast('Error', 'Account details not found.', 'error');
                return;
            }

            // Dispatch the event with the selected policy details and account details
            this.dispatchEvent(new CustomEvent('accountselectioncomplete', {
                detail: {
                    account: accountDetails,
                    policy: selectedPolicy
                }
            }));
        } catch (error) {
            console.error('Error processing policy selection:', error);
            this.showToast('Error', 'Failed to process policy selection: ' + (error.body?.message || error.message), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handlePolicySelected(event) {
        this.selectedPolicyId = event.detail.value;
    }

    async handleSubmit(event) {
        event.preventDefault();

        this.dispatchEvent(new CustomEvent('accountselected', {
            detail: {
                account: this.selectedAccountId,
            }
        }));

        try {
            const policyData = this.getPolicyData();

            if (!policyData) {
                this.showToast('Error', 'Please fill out all required policy fields before submitting.', 'error');
                return;
            }

            this.isLoading = true;
            const result = await submitPolicyDetails({
                policyDetails: policyData,
                accountId: this.selectedAccountId,
                department: this.department
            });
            this.dispatchEvent(new CustomEvent('accountselectioncomplete', {
                detail: {
                    account: result.account,
                    policy: result.policy
                }
            }));
        } catch (error) {
            console.error('Error submitting CAO details:', error);
            this.showToast('Error', 'Failed to submit CAO details: ' + (error.body?.message || error.message), 'error');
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
}