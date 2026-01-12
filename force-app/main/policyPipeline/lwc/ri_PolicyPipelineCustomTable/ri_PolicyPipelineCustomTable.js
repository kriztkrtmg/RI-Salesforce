/**
 * @description Custom Policy Table Component for Prospect Pipeline
 * @author Renegade
 * @group Policy Pipeline
 */
import { LightningElement, api, track } from 'lwc';
import { tagColors, statusColors, formatPolicyLabel } from 'c/ri_PolicyPipelineUtils';

export default class Ri_PolicyPipelineCustomTable extends LightningElement {
    @api policies = [];
    @api loading = false;
    @api totalCount = 0;
    @api pageSize = 25;
    @api pageNumber = 1;

    @track selectedRows = new Set();
    @track selectAll = false;

    get hasPolicies() {
        return this.policies && this.policies.length > 0;
    }

    get formattedPolicies() {
        if (!this.policies || this.policies.length === 0) {
            return [];
        }
        
        return this.policies.map(policy => {
            const tag = policy.tag || '';
            const status = policy.VRNA__Status__c || '';
            const statusColor = statusColors[status] || { bg: '#d3d3d3', text: '#666666' };
            
            // Format dates
            const addedDate = policy.CreatedDate 
                ? new Date(policy.CreatedDate).toLocaleDateString('en-US', {
                    year: 'numeric',
                    month: 'short',
                    day: '2-digit'
                })
                : '';
            
            const effectiveDate = policy.VRNA__Effective_Date__c
                ? new Date(policy.VRNA__Effective_Date__c + 'T00:00:00').toLocaleDateString('en-US', {
                    year: 'numeric',
                    month: 'short',
                    day: '2-digit'
                })
                : '';
            
            // Calculate days since status (using CreatedDate as fallback for status change date)
            const statusDaysText = this.calculateDaysSinceStatus(policy.CreatedDate, policy.LastModifiedDate);
            
            // Get producer and account manager names
            const primaryProducer = policy.VRNA__Primary_Producer__r?.Name || 
                                   policy.primaryProducer || 
                                   '';
            const accountManager = policy.VRNA__Account_Manager__r?.Name || 
                                 policy.accountManager || 
                                 '';
            
            // Get next best actions
            const nextActions = this.getNextBestActions(status);
            const mainAction = nextActions[0] || { label: 'Actions', eventName: 'action' };
            const dropDownActions = nextActions.slice(1);
            
            return {
                ...policy,
                displayStatus: status,
                statusStyle: `background-color: ${statusColor.bg}; color: ${statusColor.text}; padding: 4px 12px; border-radius: 16px; font-weight: 600; font-size: 12px; white-space: nowrap;`,
                statusDaysText: statusDaysText,
                displayAccountName: policy.accountName || '',
                accountLink: policy.accountLink || '',
                displayPolicyName: formatPolicyLabel(policy.accountName, policy.VRNA__Policy_Type__c) || policy.Name || '',
                policyLink: policy.policyLink || '',
                displayAddedDate: addedDate,
                displayEffectiveDate: effectiveDate,
                formattedPremium: this.formatCurrency(policy.VRNA__Initial_Premium_Amount__c),
                displaySource: policy.ReferralSource || '',
                displayPrimaryProducer: primaryProducer,
                displayAccountManager: accountManager,
                displayActionLabel: mainAction.label,
                actionEventName: mainAction.eventName,
                hasDropDownActions: dropDownActions.length > 0,
                dropDownActions: dropDownActions,
                selected: this.selectedRows.has(policy.Id)
            };
        });
    }

    calculateDaysSinceStatus(createdDate, lastModifiedDate) {
        if (!createdDate && !lastModifiedDate) return '';
        
        // Use LastModifiedDate if available, otherwise use CreatedDate
        const statusDate = lastModifiedDate ? new Date(lastModifiedDate) : new Date(createdDate);
        const today = new Date();
        
        // Reset time to midnight for both dates to calculate calendar days difference
        today.setHours(0, 0, 0, 0);
        statusDate.setHours(0, 0, 0, 0);
        
        const diffTime = today - statusDate;
        const diffDays = Math.floor(diffTime / (1000 * 60 * 60 * 24));
        
        if (diffDays < 0) return '';
        if (diffDays === 0) return 'Since today';
        if (diffDays === 1) return 'Since 1 day';
        return `Since ${diffDays} days`;
    }

    getNextBestActions(status) {
        const actionMap = {
            'Pre-Qualification': [
                { label: 'Explore Markets', eventName: 'exploremarkets' },
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Create Proposal', eventName: 'addquote' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Quoting': [
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Create Proposal', eventName: 'addquote' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Submission to Carrier(s)': [
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Create Proposal', eventName: 'addquote' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Proposal': [
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Pending': [
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ]
        };
        
        return actionMap[status] || [{ label: 'Send Portal Link', eventName: 'sendportallink' }];
    }

    formatCurrency(value) {
        if (!value && value !== 0) return '';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }).format(value);
    }

    get totalPages() {
        return Math.ceil(this.totalCount / this.pageSize) || 1;
    }

    get disablePrevious() {
        return this.pageNumber <= 1;
    }

    get disableNext() {
        return this.pageNumber >= this.totalPages;
    }

    get startRecord() {
        if (this.totalCount === 0) return 0;
        return ((this.pageNumber - 1) * this.pageSize) + 1;
    }

    get endRecord() {
        const end = this.pageNumber * this.pageSize;
        return end > this.totalCount ? this.totalCount : end;
    }

    get isAllSelected() {
        return this.selectAll;
    }

    handleSelectAll(event) {
        this.selectAll = event.target.checked;
        this.selectedRows = new Set();
        
        if (this.selectAll) {
            this.policies.forEach(policy => {
                this.selectedRows.add(policy.Id);
            });
        }

        this.dispatchSelectionEvent();
    }

    handleRowSelect(event) {
        const policyId = event.currentTarget.dataset.id;
        
        if (event.target.checked) {
            this.selectedRows.add(policyId);
        } else {
            this.selectedRows.delete(policyId);
            this.selectAll = false;
        }

        this.dispatchSelectionEvent();
    }

    isRowSelected(policyId) {
        return this.selectedRows.has(policyId);
    }

    dispatchSelectionEvent() {
        const selectedPolicies = this.policies.filter(p => this.selectedRows.has(p.Id));
        this.dispatchEvent(new CustomEvent('rowselection', {
            detail: { 
                selectedRows: selectedPolicies, 
                selectedIds: Array.from(this.selectedRows),
                dispatchedRows: selectedPolicies.map(p => ({
                    Id: p.Id,
                    Name: p.Name,
                    tag: p.tag,
                    VRNA__Expiration_Date__c: p.VRNA__Expiration_Date__c
                }))
            }
        }));
    }

    handleActions(event) {
        const policyId = event.currentTarget.dataset.id;
        const policy = this.formattedPolicies.find(p => p.Id === policyId);
        if (policy) {
            this.dispatchEvent(new CustomEvent('actionclick', {
                detail: { 
                    policyId: policyId,
                    eventName: policy.actionEventName
                }
            }));
        }
    }

    handleMenuSelect(event) {
        const policyId = event.currentTarget.dataset.id;
        const selectedLabel = event.detail.value;
        const policy = this.formattedPolicies.find(p => p.Id === policyId);
        
        if (policy && policy.dropDownActions) {
            const selectedAction = policy.dropDownActions.find(action => action.label === selectedLabel);
            if (selectedAction) {
                this.dispatchEvent(new CustomEvent('actionclick', {
                    detail: { 
                        policyId: policyId,
                        eventName: selectedAction.eventName
                    }
                }));
            }
        }
    }

    handleActivityClick(event) {
        const policyId = event.detail.rowId;
        this.dispatchEvent(new CustomEvent('actionclick', {
            detail: { 
                policyId: policyId,
                eventName: 'communication'
            }
        }));
    }

    handlePreviousPage() {
        if (this.pageNumber > 1) {
            this.pageNumber--;
            this.dispatchPageNavigate();
        }
    }

    handleNextPage() {
        if (this.pageNumber < this.totalPages) {
            this.pageNumber++;
            this.dispatchPageNavigate();
        }
    }

    dispatchPageNavigate() {
        this.dispatchEvent(new CustomEvent('pagenavigate', {
            detail: { pageNumber: this.pageNumber }
        }));
    }

    @api
    clearSelection() {
        this.selectedRows = new Set();
        this.selectAll = false;
        this.dispatchSelectionEvent();
    }

    @api
    resetSelection() {
        this.clearSelection();
    }
}
