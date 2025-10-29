import { LightningElement, api } from 'lwc';

export default class RI_QuickSubmissionSummaryCard extends LightningElement {
    @api account;
    @api policy;

    get hasData() {
        return this.policy;
    }

    get hasAccountData() {
        return this.account;
    }

    get accountName() {
        if (!this.account) { return '-'; }
        if (this.account.Name) { return this.account.Name; }
        if (this.account.firstName && this.account.lastName) {
            return `${this.account.firstName} ${this.account.lastName}`;
        }
        return '-';
    }

    get accountPhone() {
        return this.account?.Phone || this.account?.Home_Phone_Number__c || '-';
    }

    get accountAddress() {
        if (!this.account) { return '-'; }
        if (this.account.ShippingStreet && this.account.ShippingCity) {
            return `${this.account.ShippingStreet}, ${this.account.ShippingCity}, ${this.account.ShippingStateCode} ${this.account.ShippingPostalCode}`;
        }
        return '-';
    }

    get policyNumber() {
        return this.policy?.VRNA__Policy_Number__c || '-';
    }

    // Billing details getters
    get billingType() {
        return this.policy?.VRNA__Billing_Type__c || '-';
    }

    get billingFrequency() {
        return this.policy?.VRNA__Billing_Frequency__c || '-';
    }

    get policyInitialPremium() {
        return this.policy?.VRNA__Initial_Premium_Amount__c;
    }

    get initialAmountCollected() {
        const amt = this.policy?.Initial_Amount_Collected__c;
        // Handle different data types
        if (amt === null || amt === undefined || amt === '') {
            return '-';
        }
        
        // Convert to number if it's a string
        const numValue = typeof amt === 'number' ? amt : parseFloat(amt);
        return !isNaN(numValue) && numValue > 0 ? `$${numValue.toLocaleString()}` : '-';
    }

    get billedViaBroker() {
        return this.policy?.Billed_Via_Broker__c ? 'Yes' : 'No';
    }

    get billingCompanyId() {
        return this.policy?.VRNA__Billing_Company__c || null;
    }

    get agencyCode() {
        return this.policy?.VRNA__Agency_Code__c || '-';
    }

    get paymentMethod() {
        return this.policy?.Payment_Type__c || '-';
    }

    get payMode() {
        return this.policy?.Pay_Mode__c || '-';
    }

    get hasBillingData() {
        if (!this.policy) return false;

        // Show billing section only when all key billing details are present
        return this.policy.VRNA__Billing_Type__c &&
               this.policy.VRNA__Billing_Frequency__c &&
               this.policy.VRNA__Initial_Premium_Amount__c &&
               this.policy.Initial_Amount_Collected__c &&
               this.policy.VRNA__Agency_Code__c &&
               this.policy.Payment_Type__c &&
               this.policy.Pay_Mode__c;
    }
}
