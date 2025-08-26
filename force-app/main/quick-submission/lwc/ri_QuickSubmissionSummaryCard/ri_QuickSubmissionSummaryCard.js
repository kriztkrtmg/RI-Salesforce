import { LightningElement, api } from 'lwc';

export default class RI_QuickSubmissionSummaryCard extends LightningElement {
    @api account;
    @api policy;
    @api policyData; // For components that pass policy data instead of policy object

    get hasData() {
        return this.policy || this.policyData;
    }

    get hasAccountData() {
        return this.account;
    }

    get summaryTitle() {
        if (this.hasAccountData) {
            return 'Quick Submission Summary';
        }
        return 'Policy Summary';
    }

    get accountName() {
        if (!this.account) return '';
        if (this.account.Name) return this.account.Name;
        if (this.account.firstName && this.account.lastName) {
            return `${this.account.firstName} ${this.account.lastName}`;
        }
        return 'N/A';
    }

    get accountType() {
        if (!this.account) return '';
        if (this.account.RecordType && this.account.RecordType.Name) {
            return this.account.RecordType.Name;
        }
        return 'N/A';
    }

    get accountPhone() {
        if (!this.account) return '';
        return this.account.Phone || this.account.homePhone || 'N/A';
    }

    get accountEmail() {
        if (!this.account) return '';
        return this.account.Email__c || this.account.email || 'N/A';
    }

    get policyNumber() {
        if (this.policy) {
            return this.policy.Name || this.policy.policyNumber || 'N/A';
        }
        if (this.policyData) {
            return this.policyData.Name || this.policyData.policyNumber || 'N/A';
        }
        return 'N/A';
    }

    get policyStatus() {
        if (this.policy) {
            return this.policy.VRNA__Status__c || 'N/A';
        }
        if (this.policyData) {
            return this.policyData.VRNA__Status__c || 'N/A';
        }
        return 'N/A';
    }

    get policyType() {
        if (this.policy) {
            return this.policy.Policy_Type__c || this.policy.policyCoverageType || 'N/A';
        }
        if (this.policyData) {
            return this.policyData.Policy_Type__c || this.policyData.policyCoverageType || 'N/A';
        }
        return 'N/A';
    }

    get effectiveDate() {
        if (this.policy) {
            if (this.policy.VRNA__Effective_Date__c) {
                return new Date(this.policy.VRNA__Effective_Date__c).toLocaleDateString();
            }
            if (this.policy.effectiveDate) {
                return new Date(this.policy.effectiveDate).toLocaleDateString();
            }
        }
        if (this.policyData) {
            if (this.policyData.VRNA__Effective_Date__c) {
                return new Date(this.policyData.VRNA__Effective_Date__c).toLocaleDateString();
            }
            if (this.policyData.effectiveDate) {
                return new Date(this.policyData.effectiveDate).toLocaleDateString();
            }
        }
        return 'N/A';
    }

    get expirationDate() {
        if (this.policy) {
            if (this.policy.VRNA__Expiration_Date__c) {
                return new Date(this.policy.VRNA__Expiration_Date__c).toLocaleDateString();
            }
            if (this.policy.expirationDate) {
                return new Date(this.policy.expirationDate).toLocaleDateString();
            }
        }
        if (this.policyData) {
            if (this.policyData.VRNA__Expiration_Date__c) {
                return new Date(this.policyData.VRNA__Expiration_Date__c).toLocaleDateString();
            }
            if (this.policyData.expirationDate) {
                return new Date(this.policyData.expirationDate).toLocaleDateString();
            }
        }
        return 'N/A';
    }

    get premiumAmount() {
        if (this.policy) {
            if (this.policy.VRNA__Initial_Premium_Amount__c) {
                return `$${parseFloat(this.policy.VRNA__Initial_Premium_Amount__c).toLocaleString()}`;
            }
            if (this.policy.premium) {
                return `$${parseFloat(this.policy.premium).toLocaleString()}`;
            }
        }
        if (this.policyData) {
            if (this.policyData.VRNA__Initial_Premium_Amount__c) {
                return `$${parseFloat(this.policyData.VRNA__Initial_Premium_Amount__c).toLocaleString()}`;
            }
            if (this.policyData.premium) {
                return `$${parseFloat(this.policyData.premium).toLocaleString()}`;
            }
        }
        return 'N/A';
    }

    get issuingCarrier() {
        if (this.policy) {
            if (this.policy.VRNA__Issuing_Carrier__r && this.policy.VRNA__Issuing_Carrier__r.Name) {
                return this.policy.VRNA__Issuing_Carrier__r.Name;
            }
            if (this.policy.VRNA__Issuing_Carrier__c) {
                return this.policy.VRNA__Issuing_Carrier__c;
            }
        }
        if (this.policyData) {
            if (this.policyData.VRNA__Issuing_Carrier__r && this.policyData.VRNA__Issuing_Carrier__r.Name) {
                return this.policyData.VRNA__Issuing_Carrier__r.Name;
            }
            if (this.policyData.VRNA__Issuing_Carrier__c) {
                return this.policyData.VRNA__Issuing_Carrier__c;
            }
        }
        return 'N/A';
    }

    get department() {
        if (this.policy) {
            return this.policy.Department__c || this.policy.department || 'N/A';
        }
        if (this.policyData) {
            return this.policyData.Department__c || this.policyData.department || 'N/A';
        }
        return 'N/A';
    }
}
