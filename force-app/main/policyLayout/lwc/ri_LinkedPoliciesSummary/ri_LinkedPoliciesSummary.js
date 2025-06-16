import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getPoliciesOnAccount from '@salesforce/apex/RI_LinkedPolicySummaryController.getPoliciesOnAccount';


const ACCOUNT_FIELD = 'VRNA__Policy__c.VRNA__Account__c';

export default class RiLinkedPoliciesSummary extends LightningElement {
    @api recordId; // Current Policy Id
    accountId;
    @track policies = [];
    @track groupedPolicies = [];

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
            this.policies = this.processPolicies(data);
            this.groupAndCategorizePolicies();
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.policies = [];
            this.groupedPolicies = [];
        }
    }

    connectedCallback() {
        this.groupAndCategorizePolicies();
    }

    groupAndCategorizePolicies() {
        const today = new Date();
        const groups = {};

        (this.policies || []).forEach(policy => {
            const lob = policy.policyType || 'Other';
            if (!groups[lob]) {
                groups[lob] = { Current: [], Prior: [], Prospect: [] };
            }
            const eff = policy.effectiveDate ? new Date(policy.effectiveDate) : null;
            const exp = policy.expirationDate ? new Date(policy.expirationDate) : null;

            if (!eff) {
                // No effective date, treat as Prospect
                groups[lob].Prospect.push(policy);
            } else if (exp && exp < today) {
                groups[lob].Prior.push(policy);
            } else if (eff > today) {
                groups[lob].Prospect.push(policy);
            } else {
                groups[lob].Current.push(policy);
            }
        });

        this.groupedPolicies = Object.keys(groups).map(lob => {
            const tabs = [];
            if (groups[lob].Current.length) tabs.push('Current');
            if (groups[lob].Prior.length) tabs.push('Prior');
            if (groups[lob].Prospect.length) tabs.push('Prospect');
            return {
                type: lob,
                policiesByTab: groups[lob],
                availableTabs: tabs,
                activeTab: tabs[0] // default to first available
            };
        });
    }

    handleTabChange(event) {
        const lob = event.target.dataset.lob;
        const tab = event.target.value;
        this.groupedPolicies = this.groupedPolicies.map(group =>
            group.type === lob ? { ...group, activeTab: tab } : group
        );
    }

    processPolicies(policies) {
        return policies.map(policy => ({
            ...policy,
            quotesRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/Quotes1__r/view`,
            documentRequestRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/Document_Requests__r/view`,
            claimRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/VRNA__Claims6__r/view`,
            changeRequestRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/VRNA__Change_Requests_Endorsements__r/view`
        }));
    }
} 