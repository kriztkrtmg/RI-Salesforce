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

    formatShortDate(dateString) {
        if (!dateString) return '';
        const date = new Date(dateString);
        const day = String(date.getDate()).padStart(2, '0');
        const month = date.toLocaleString('en-US', { month: 'short' });
        const year = String(date.getFullYear()).slice(-2);
        const currentYear = new Date().getFullYear();

        // Only show year if it's not the current year
        return date.getFullYear() === currentYear
            ? `${day}-${month}`
            : `${day}-${month}-${year}`;
    }

    processPolicies(policies) {
        console.log('@@policies', JSON.stringify(policies));
        return policies.map(policy => ({
            ...policy,
            quotesRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/Quotes1__r/view`,
            documentRequestRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/Document_Requests__r/view`,
            claimRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/VRNA__Claims6__r/view`,
            changeRequestRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/VRNA__Change_Requests_Endorsements__r/view`,
            openTasksRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/Tasks/view`,
            statusPillClass: this.getStatusPillClass(policy.status),
            shortEffectiveDate: this.formatShortDate(policy.effectiveDate),
            currentAnnualPremium: Number(policy.currentAnnualPremium || 0).toLocaleString('en-US', {
                style: 'currency',
                currency: 'USD',
                minimumFractionDigits: 2
            }),
            initialPremium: Number(policy.initialPremium || 0).toLocaleString('en-US', {
                style: 'currency',
                currency: 'USD',
                minimumFractionDigits: 2
            }),
            targetPremium: Number(policy.targetPremium || 0).toLocaleString('en-US', {
                style: 'currency',
                currency: 'USD',
                minimumFractionDigits: 2
            })
        }));
    }
    getStatusPillClass(status) {
        // Group statuses by color/category  
        const prospectingStatuses = ['Pre-Qualification'];
        const quotingStatuses = ['Quoting'];
        const proposalStatuses = ['Proposal'];
        const pendingStatuses = ['Pending'];
        const expiredStatuses = ['Expired'];
        const cancelledStatuses = ['Cancelled', 'Not Written (Not Sold)', 'Flat Cancelled'];
        const pendingCancellationStatuses = ['Pending Cancellation','Non-Renewed'];
        const newStatuses = ['New'];
        // All others are considered "in-effect" (active)

        if (prospectingStatuses.includes(status)) {
            return 'filter-tag prospecting-tag';
        }
        if (quotingStatuses.includes(status)) {
            return 'filter-tag quoting-tag';
        }
        if (proposalStatuses.includes(status)) {
            return 'filter-tag proposal-tag';
        }
        if (pendingStatuses.includes(status)) {
            return 'filter-tag pending-tag';
        }
        if (expiredStatuses.includes(status)) {
            return 'filter-tag expired-tag';
        }
        if (cancelledStatuses.includes(status)) {
            return 'filter-tag cancelled-tag';
        }
        if (pendingCancellationStatuses.includes(status)) {
            return 'filter-tag pending-cancellation-tag';
        }
        if (newStatuses.includes(status)) {
            return 'filter-tag new-tag';
        }
        // Default: in-effect/active
        return 'filter-tag';
    }
} 