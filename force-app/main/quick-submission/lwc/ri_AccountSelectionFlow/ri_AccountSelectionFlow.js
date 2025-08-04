import { LightningElement, track, wire } from 'lwc';
import { getRecord, getFieldValue } from "lightning/uiRecordApi";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getProspectivePolicies from '@salesforce/apex/RI_QuickSubmissionService.getProspectivePolicies';
import submitPolicyDetails from '@salesforce/apex/RI_QuickSubmissionService.submitPolicyDetails';

// Import Account field references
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

export default class RiAccountSelectionFlow extends LightningElement {
    @track selectedAccountId = '';
    @track selectedPolicyId = '';

    @track accountPolicies = [];
    @track accountDetails = null;
    @track department = null;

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

    @wire(getProspectivePolicies, { accountId: "$selectedAccountId" })
    wiredPolicies({ data, error }) {
      if (data) {
        this.accountPolicies = data;
      } else if (error) {
        console.error('Error fetching policies:', error);
      }
    }

    @wire(getRecord, { recordId: "$selectedAccountId", fields: COMMON_ACCOUNT_FIELDS })
    wiredAccount({ data, error }) {      
      if (data) {
        this.accountDetails = this.processAccountData(data);
        console.log('accountDetails', this.accountDetails);
      } else if (error) {
        console.error('Error fetching account:', error);
        this.accountDetails = null;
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
            const city =  this.getFieldValue(fields, 'BillingCity');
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
    }

    handlePolicySelected(event) {
        this.selectedPolicyId = event.detail.value;
    }

    async handleSubmit(event) {
        event.preventDefault();
    
        this.dispatchEvent(new CustomEvent('accountselected', { detail: {
        account: this.selectedAccountId,
          // policy: this.accountPolicies
        } }));

        try {
            const policyData = this.getPolicyData();
            console.log('policyData', policyData);
            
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
            console.log('result', result);
            this.dispatchEvent(new CustomEvent('caoformcomplete', {
                detail: {
                    isValid: true,
                    formData: policyData,
                    result: result
                }
            }));
        } catch (error) {
            console.error('Error submitting CAO details:', error);
            this.showToast('Error', 'Failed to submit CAO details: ' + (error.body?.message || error.message), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // Getters for formatted links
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
        
        // Check validation first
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