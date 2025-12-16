import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getPoliciesOnAccount from '@salesforce/apex/RI_LinkedPolicySummaryController.getPoliciesOnAccount';

const ACCOUNT_FIELD = 'VRNA__Policy__c.VRNA__Account__c';
const ACCOUNT_TYPE_FIELD = 'VRNA__Policy__c.VRNA__Account__r.RecordType.Name';
const ACCOUNT_RECORD_FIELD = 'VRNA__Policy__c.VRNA__Account__c';

export default class RiLinkedPoliciesSummary extends LightningElement {
    @api recordId; // Current Policy Id
    error;
    accountId;
    accountType;
    accountRecord;
    @track policies = [];
    @track groupedPolicies = [];
    @track selectedPolicyId;
    @track isModalOpen = false;
    @track isAddPolicyModalOpen = false;
    @track flowApiName;
    @track flowInputVariables = [];
    @track openSections = [];
    @track hasRendered = false;
    wiredPoliciesResult;

    @wire(getRecord, { recordId: '$recordId', fields: [ACCOUNT_FIELD, ACCOUNT_TYPE_FIELD, ACCOUNT_RECORD_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            // Safely get accountId
            this.accountId = data.fields.VRNA__Account__c?.value;
            this.accountRecord = this.accountId;
            
            // Safely get accountType with null checks
            const accountRelationship = data.fields.VRNA__Account__r?.value;
            if (accountRelationship?.fields?.RecordType?.value?.fields?.Name?.value) {
                this.accountType = accountRelationship.fields.RecordType.value.fields.Name.value;
            } else {
                this.accountType = null;
            }
            
            // Set flow API name based on account type, default to Personal if account type is not accessible
            if (this.accountType && this.accountType.toLowerCase().includes('business')) {
                this.flowApiName = 'Veruna_Commercial_Track';
            } else {
                this.flowApiName = 'Veruna_Personal_Track';
            }
        } else if (error) {
            this.error = error;
            this.accountId = undefined;
            this.accountType = null;
            this.accountRecord = undefined;
        }
    }

    @wire(getPoliciesOnAccount, { accountId: '$accountId' })
    wiredPolicies(result) {
        this.wiredPoliciesResult = result;
        if (result.data) {
            this.policies = this.processPolicies(result.data);
            this.groupAndCategorizePolicies();
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error;
            this.policies = [];
            this.groupedPolicies = [];
        }
    }

    groupAndCategorizePolicies() {
        const today = new Date();
        const tabGroups = {
            Current: {},
            Prior: {}
        };

        (this.policies || []).forEach(policy => {
            const lob = policy.policyType || 'Other';
            const eff = policy.effectiveDate ? new Date(policy.effectiveDate) : null;
            const exp = policy.expirationDate ? new Date(policy.expirationDate) : null;

            // Merge Current and Prospect
            let tabKey;
            if (!eff) {
                tabKey = 'Current';
            } else if (exp && exp < today) {
                tabKey = 'Prior';
            } else {
                tabKey = 'Current';
            }

            if (!tabGroups[tabKey][lob]) {
                tabGroups[tabKey][lob] = [];
            }
            tabGroups[tabKey][lob].push(policy);
        });

        // Sort policies by effectiveDate ascending, nulls last
        const sortPolicies = (a, b) => {
            if (!a.effectiveDate && !b.effectiveDate) return 0;
            if (!a.effectiveDate) return 1;
            if (!b.effectiveDate) return -1;
            return new Date(a.effectiveDate) - new Date(b.effectiveDate);
        };

        this.groupedPolicies = [
            {
                tabName: 'Current',
                label: 'Current',
                lobGroups: Object.keys(tabGroups.Current).map(lob => ({
                    type: lob,
                    policies: tabGroups.Current[lob].slice().sort(sortPolicies)
                })).filter(group => group.policies.length > 0)
            },
            {
                tabName: 'Prior',
                label: 'Prior',
                lobGroups: Object.keys(tabGroups.Prior).map(lob => ({
                    type: lob,
                    policies: tabGroups.Prior[lob].slice().sort(sortPolicies)
                })).filter(group => group.policies.length > 0)
            }
        ].filter(tab => tab.lobGroups.length > 0);

        // Set all sections to be open by default
        this.openSections = this.groupedPolicies.flatMap(tab => 
            tab.lobGroups.map(group => group.type)
        );
        console.log('Open sections set to:', this.openSections);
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
            openTasksRelatedListUrl: `/lightning/r/VRNA__Policy__c/${policy.id}/related/OpenActivities/view`,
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
        return this.policies && this.policies.length > 0? `(${this.policies.length})` : '';
    }

    handleSectionToggle(event) {
        console.log('Section toggle event:', event.detail);
    }

    toggleSection(event) {
        const sectionName = event.currentTarget.dataset.section;
        const section = event.currentTarget.closest('.accordion-section');
        const content = section.querySelector('.accordion-content');
        const icon = event.currentTarget.querySelector('.accordion-icon');
        
        if (content.style.display === 'none') {
            content.style.display = 'block';
            icon.iconName = 'utility:chevrondown';
        } else {
            content.style.display = 'none';
            icon.iconName = 'utility:chevronright';
        }
    }

    get openSectionsList() {
        if (!this.groupedPolicies || this.groupedPolicies.length === 0) {
            return [];
        }
        const sections = this.groupedPolicies.flatMap(tab => 
            tab.lobGroups.map(group => group.type)
        );
        console.log('Open sections getter returning:', sections);
        return sections;
    }

    renderedCallback() {
        if (!this.hasRendered && this.groupedPolicies && this.groupedPolicies.length > 0) {
            this.hasRendered = true;
            // Use setTimeout to ensure the accordion is fully rendered
            setTimeout(() => {
                console.log('Attempting to open accordion sections');
                // Try multiple approaches to open sections
                this.openAllSections();
            }, 300);
        }
    }

    openAllSections() {
        // Method 1: Try to find and click accordion section buttons
        const sections = this.template.querySelectorAll('lightning-accordion-section');
        console.log('Found sections:', sections.length);
        
        sections.forEach((section, index) => {
            setTimeout(() => {
                // Try to find the button inside the section
                const button = section.querySelector('button[aria-expanded]');
                if (button) {
                    console.log(`Clicking section ${index + 1}:`, button.getAttribute('aria-expanded'));
                    if (button.getAttribute('aria-expanded') === 'false') {
                        button.click();
                    }
                } else {
                    // Try alternative selectors
                    const summaryAction = section.querySelector('.slds-accordion__summary-action');
                    if (summaryAction) {
                        console.log(`Clicking section ${index + 1} via summary action`);
                        summaryAction.click();
                    }
                }
            }, index * 100); // Stagger the clicks
        });
    }

    handleAddPolicyClick() {
        if (!this.accountId) {
            this.showToast('Error', 'Unable to access Account information. Please ensure you have the necessary permissions.', 'error');
            return;
        }
        this.isAddPolicyModalOpen = true;
        this.flowInputVariables = [
            { name: 'varAccountID', type: 'String', value: this.accountId },
            { name: 'varAccountRecord', type: 'SObject', value: this.accountRecord },
            { name: 'trigger_source', type: 'String', value: 'PolicyQuickAdd' }
        ];
    }

    handleFlowStatusChange(event) {
        if (event.detail.status === 'FINISHED' || event.detail.status === 'FINISHED_SCREEN') {
            this.isAddPolicyModalOpen = false;
            // Refresh the data using refreshApex
            this.refreshData();
            this.showToast('Policy Added', 'The policy has been added successfully', 'success');
        }
    }

    async refreshData() {
        try {
            // Refresh the wire service to get updated data
            await refreshApex(this.wiredPoliciesResult);
        } catch (error) {
            console.error('Error refreshing data:', error);
        }
    }
    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}