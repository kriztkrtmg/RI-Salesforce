import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getPoliciesOnAccount from '@salesforce/apex/RI_LinkedPolicySummaryController.getPoliciesOnAccount';


const ACCOUNT_FIELD = 'VRNA__Policy__c.VRNA__Account__c';

export default class RiLinkedPoliciesSummary extends LightningElement {
    @api recordId; // Current Policy Id
    error;
    accountId;
    @track policies = [];
    @track groupedPolicies = [];
    @track selectedPolicyId;
    @track isModalOpen = false;
    @track isAddPolicyModalOpen = false;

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

    groupAndCategorizePolicies() {
        const today = new Date();
        const tabGroups = {
            Current: {},
            Prior: {},
            Prospect: {}
        };

        (this.policies || []).forEach(policy => {
            const lob = policy.policyType || 'Other';
            const eff = policy.effectiveDate ? new Date(policy.effectiveDate) : null;
            const exp = policy.expirationDate ? new Date(policy.expirationDate) : null;

            let tabKey;
            if (!eff) {
                // No effective date, treat as Prospect
                tabKey = 'Prospect';
            } else if (exp && exp < today) {
                tabKey = 'Prior';
            } else if (eff > today) {
                tabKey = 'Prospect';
            } else {
                tabKey = 'Current';
            }

            if (!tabGroups[tabKey][lob]) {
                tabGroups[tabKey][lob] = [];
            }
            tabGroups[tabKey][lob].push(policy);
        });

        this.groupedPolicies = [
            {
                tabName: 'Current',
                label: 'Current',
                lobGroups: Object.keys(tabGroups.Current).map(lob => ({
                    type: lob,
                    policies: tabGroups.Current[lob]
                })).filter(group => group.policies.length > 0)
            },
            {
                tabName: 'Prospect',
                label: 'Future',
                lobGroups: Object.keys(tabGroups.Prospect).map(lob => ({
                    type: lob,
                    policies: tabGroups.Prospect[lob]
                })).filter(group => group.policies.length > 0)
            },
            {
                tabName: 'Prior',
                label: 'Prior',
                lobGroups: Object.keys(tabGroups.Prior).map(lob => ({
                    type: lob,
                    policies: tabGroups.Prior[lob]
                })).filter(group => group.policies.length > 0)
            }
        ].filter(tab => tab.lobGroups.length > 0);
    }

    handlePolicyHover(event) {
        const policyId = event.currentTarget.dataset.policyId;
        this.selectedPolicyId = policyId;
        this.isModalOpen = true;
    }

    handleModalClose() {
        this.isModalOpen = false;
        this.selectedPolicyId = null;
    }

    handleAddPolicyModalClose() {
        this.isAddPolicyModalOpen = false;
    }

    formatShortDate(dateString) {
        if (!dateString) return '';
        const date = new Date(dateString);
        const day = String(date.getDate()).padStart(2, '0');
        const month = date.toLocaleString('en-US', { month: 'short' });
        const year = String(date.getFullYear()).slice(-2);

        // Only show year if it's not the current year
        return `${day}-${month}-${year}`;
    }

    processPolicies(policies) {
        return policies.map(policy => ({
            ...policy,
            quotesRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/Quotes1__r/view`,
            documentRequestRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/Document_Requests__r/view`,
            claimRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/VRNA__Claims6__r/view`,
            changeRequestRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/VRNA__Change_Requests_Endorsements__r/view`,
            openTasksRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/Tasks/view`,
            statusPillClass: this.getStatusPillClass(policy.status),
            shortEffectiveDate: this.formatShortDate(policy.effectiveDate),
            isFuturePolicy: policy.effectiveDate > new Date(),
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
        const prospectingStatuses = ['Pre-Qualification', 'Pre-Renewal', 'Renewal Prep'];
        const quotingStatuses = ['Quoting'];
        const proposalStatuses = ['Proposal'];
        const pendingStatuses = ['Pending'];
        const expiredStatuses = ['Expired'];
        const cancelledStatuses = ['Cancelled', 'Not Written (Not Sold)', 'Flat Cancelled'];
        const pendingCancellationStatuses = ['Pending Cancellation','Non-Renewed'];
        const newStatuses = ['New'];
        const riskReviewStatuses = ['Policy Review'];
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
        if (riskReviewStatuses.includes(status)) {
            return 'filter-tag risk-review-tag';
        }
        // Default: in-effect/active
        return 'filter-tag';
    }

    get policiesCount() {
        return this.policies && this.policies.length > 0? `- (${this.policies.length})` : '';
    }

    handleAddPolicyClick() {
        this.isAddPolicyModalOpen = true;
    }
}