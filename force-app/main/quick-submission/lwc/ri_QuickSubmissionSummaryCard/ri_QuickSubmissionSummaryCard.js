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
        if (this.account.ShippingStreet && this.account.ShippingCity) {
            return `${this.account.ShippingStreet}, ${this.account.ShippingCity}, ${this.account.ShippingStateCode} ${this.account.ShippingPostalCode}`;
        }
        return '-';
    }

    get effectiveDate() {
        if (this.policy.VRNA__Effective_Date__c) {
            return new Date(this.policy.VRNA__Effective_Date__c).toLocaleDateString();
        }
        return '-';
    }

    get expirationDate() {
        if (this.policy.VRNA__Expiration_Date__c) {
            return new Date(this.policy.VRNA__Expiration_Date__c).toLocaleDateString();
        }
        return '-';
    }

    get policyStatus() {
        return this.policy.VRNA__Status__c || '-';
    }

    get policyNumber() {
        return this.policy.VRNA__Policy_Number__c || '-';
    }

    get department() {
        return this.policy.VRNA__Department__c || '-';
    }

    get policyTerm() {
        return this.policy.Policy_Term__c || '-';
    }

    get approvalStatus() {
        return this.policy.Approval_Status__c || '-';
    }
}
