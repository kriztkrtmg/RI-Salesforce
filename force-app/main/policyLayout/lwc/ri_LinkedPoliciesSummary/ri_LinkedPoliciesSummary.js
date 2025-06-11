import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getPoliciesOnAccount from '@salesforce/apex/RI_LinkedPolicySummaryController.getPoliciesOnAccount';

const ACCOUNT_FIELD = 'VRNA__Policy__c.VRNA__Account__c';

export default class RiLinkedPoliciesSummary extends LightningElement {
    @api recordId; // Current Policy Id
    accountId;
    policies = [];
    groupedPolicies = [];
    error;

    @wire(getRecord, { recordId: '$recordId', fields: [ACCOUNT_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = data.fields.VRNA__Account__c.value;
        } else if (error) {
            this.error = error;
        }
    }

    @wire(getPoliciesOnAccount, { accountId: '$accountId' })
    wiredPolicies({ error, data }) {
        if (data) {
            this.policies = data;
            this.groupPolicies();
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.policies = [];
            this.groupedPolicies = [];
        }
    }

    groupPolicies() {
        const groups = {};
        this.policies.forEach(policy => {
            const type = policy.policyType || 'Other';
            if (!groups[type]) {
                groups[type] = [];
            }
            groups[type].push(policy);
        });
        this.groupedPolicies = Object.keys(groups).map(type => ({
            type,
            policies: groups[type]
        }));
    }
} 