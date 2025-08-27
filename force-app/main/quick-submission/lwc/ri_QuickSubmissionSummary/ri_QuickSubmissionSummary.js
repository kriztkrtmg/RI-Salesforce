import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

export default class RiQuickSubmissionSummary extends NavigationMixin(LightningElement) {
    @api account;
    @api policy;

    // Account Details - only fields from CAO form
    get accountName() {
        if (!this.account) return '';
        if (this.account.firstName && this.account.lastName) {
            return `${this.account.firstName} ${this.account.lastName}`;
        }
        return this.account.Name;
    }

    get accountEmail() {
        return this.account?.Email__c || this.account?.Email || 'N/A';
    }

    get accountPhone() {
        return this.account?.Phone || 'N/A';
    }

    get accountAddress() {
        if (!this.account) return 'N/A';
        const street = this.account.BillingStreet || '';
        const city = this.account.BillingCity || '';
        const state = this.account.BillingState || '';
        const zip = this.account.BillingPostalCode || '';
        return [street, city, state, zip].filter(Boolean).join(', ') || 'N/A';
    }

    get accountType() {
        return this.account?.Type || 'N/A';
    }

    // Policy Details - only fields from CAO form
    get policyNumber() {
        return this.policy?.Name || 'N/A';
    }

    get policyStatus() {
        return this.policy?.VRNA__Status__c || 'N/A';
    }

    get policyType() {
        return this.policy?.VRNA__Type__c || 'N/A';
    }

    get effectiveDate() {
        return this.policy?.VRNA__Effective_Date__c ? 
            new Date(this.policy.VRNA__Effective_Date__c).toLocaleDateString() : 'N/A';
    }

    get expirationDate() {
        return this.policy?.VRNA__Expiration_Date__c ? 
            new Date(this.policy.VRNA__Expiration_Date__c).toLocaleDateString() : 'N/A';
    }

    get premiumAmount() {
        return this.policy?.VRNA__Premium__c ? 
            `$${this.policy.VRNA__Premium__c.toLocaleString()}` : 'N/A';
    }

    get issuingCarrier() {
        return this.policy?.VRNA__Issuing_Carrier__c || 'N/A';
    }

    get department() {
        return this.policy?.VRNA__Department__c || 'N/A';
    }

    // Billing Details - only fields from billing form
    get billingFrequency() {
        return this.policy?.VRNA__Billing_Frequency__c || 'N/A';
    }

    get billingMethod() {
        return this.policy?.VRNA__Billing_Method__c || 'N/A';
    }

    get billingAccount() {
        return this.policy?.VRNA__Billing_Account__c || 'N/A';
    }

    get billingContact() {
        return this.policy?.VRNA__Billing_Contact__c || 'N/A';
    }

    get billingAddress() {
        if (!this.policy) return 'N/A';
        const street = this.policy.VRNA__Billing_Street__c || '';
        const city = this.policy.VRNA__Billing_City__c || '';
        const state = this.policy.VRNA__Billing_State__c || '';
        const zip = this.policy.VRNA__Billing_Postal_Code__c || '';
        return [street, city, state, zip].filter(Boolean).join(', ') || 'N/A';
    }

    get billingCountry() {
        return this.policy?.VRNA__Billing_Country__c || 'N/A';
    }

    get paymentTerms() {
        return this.policy?.VRNA__Payment_Terms__c || 'N/A';
    }

    get paymentMethod() {
        return this.policy?.VRNA__Payment_Method__c || 'N/A';
    }

    // Lookup field getters to display names instead of IDs
    get billingCompanyName() {
        if (!this.policy?.VRNA__Billing_Company__c) return '';
        // Check if we have relationship data (r.Name) or just the ID
        return this.policy.VRNA__Billing_Company__r?.Name || 
               this.policy.VRNA__Billing_Company__c || '';
    }

    get billingContactName() {
        if (!this.policy?.VRNA__Billing_Contact__c) return '';
        // Check if we have relationship data (r.Name) or just the ID
        return this.policy.VRNA__Billing_Contact__r?.Name || 
               this.policy.VRNA__Billing_Contact__c || '';
    }

    get billingAccountName() {
        if (!this.policy?.VRNA__Billing_Account__c) return '';
        // Check if we have relationship data (r.Name) or just the ID
        return this.policy.VRNA__Billing_Account__r?.Name || 
               this.policy.VRNA__Billing_Account__c || '';
    }

    get hasData() {
        return this.account || this.policy;
    }

    // Navigation methods
    handleGoToAccount() {
        if (this.account?.Id) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.account.Id,
                    objectApiName: 'Account',
                    actionName: 'view'
                }
            });
        }
    }

    handleGoToPolicy() {
        if (this.policy?.Id) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.policy.Id,
                    objectApiName: 'VRNA__Policy__c',
                    actionName: 'view'
                }
            });
        }
    }

    handleAddNew() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'VRNA__Policy__c',
                actionName: 'new'
            }
        });
    }
}
