/**
 * @description Custom Renewal Table Component
 * @author Renegade
 * @group Renewal Pipeline
 */
import { LightningElement, api, track } from 'lwc';

export default class Ri_customRenewalTable extends LightningElement {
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
            const status = policy.policyStatus || policy.VRNA__Status__c || '';
            
            return {
                ...policy,
                // Use the already transformed data from landing page
                displayPolicyType: policy.policyType || policy.VRNA__Policy_Type__c || '',
                displayAccountName: policy.accountName || '',
                displayCarrierName: policy.carrierName || '',
                displayCarrierLink: policy.carrierLink || '',
                displayPolicyNumber: policy.policyNumber || '',
                displayStatus: status,
                displayPrimaryProducer: policy.primaryProducer || '',
                displayAccountManager: policy.accountManager || '',
                displayExpirationDate: policy.priorExpiredPolicyExpirationDate || '',
                displayFollowUpDate: policy.followUpDate || '',
                displayFollowUpReason: policy.followUpReason || '',
                formattedPremium: this.formatCurrency(policy.VRNA__Initial_Premium_Amount__c),
                showPremiumIncrease: policy.premiumIncrease && parseFloat(policy.premiumIncrease) !== 0,
                formattedPremiumIncrease: policy.premiumIncrease ? `${policy.premiumIncrease}%` : '',
                premiumIncreaseClass: this.getPremiumIncreaseClass(policy.premiumIncrease),
                trendingIconName: this.getTrendingIconName(policy.premiumIncrease),
                trendingIconClass: this.getTrendingIconClass(policy.premiumIncrease),
                stageClass: this.getStageClass(status)
            };
        });
    }

    getStageClass(status) {
        if (!status) {
            console.log('No status provided');
            return 'stage-badge stage-default';
        }
        
        console.log('Status value:', status);
        
        const statusMap = {
            'Renewal Prep': 'stage-badge stage-renewal-prep',
            'Policy Review': 'stage-badge stage-policy-review',
            'Quoting': 'stage-badge stage-quoting',
            'Submission To Carrier': 'stage-badge stage-submission',
            'Proposal': 'stage-badge stage-proposal',
            'Pending': 'stage-badge stage-pending',
            'Lost': 'stage-badge stage-lost',
            'Non-Renewed': 'stage-badge stage-non-renewed',
            'Renewal': 'stage-badge stage-renewal',
            'Written (Sold)': 'stage-badge stage-written-sold',
            'Not Written (Not Sold)': 'stage-badge stage-not-written',
            'Flat Cancelled': 'stage-badge stage-flat-cancelled'
        };
        
        const result = statusMap[status] || 'stage-badge stage-default';
        console.log('Mapped class:', result);
        return result;
    }

    getPremiumIncreaseClass(premiumIncrease) {
        if (!premiumIncrease) return '';
        const value = parseFloat(premiumIncrease);
        // Positive values use 'percentage-up' (will be green), negative use 'percentage-down' (will be red)
        return value >= 0 ? 'percentage-up' : 'percentage-down';
    }

    getTrendingIconName(premiumIncrease) {
        if (!premiumIncrease) return 'utility:trending_up';
        const value = parseFloat(premiumIncrease);
        // Positive values use trending_up (red), negative use trending_down (green)
        return value >= 0 ? 'utility:trending_up' : 'utility:trending_down';
    }

    getTrendingIconClass(premiumIncrease) {
        if (!premiumIncrease) return 'trending-up';
        const value = parseFloat(premiumIncrease);
        // Positive values use trending-up (red), negative use trending-down (green)
        return value >= 0 ? 'trending-up' : 'trending-down';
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
            detail: { selectedRows: selectedPolicies, selectedIds: Array.from(this.selectedRows) }
        }));
    }

    handleCopyPolicyNumber(event) {
        const policyNumber = event.currentTarget.dataset.policy;
        navigator.clipboard.writeText(policyNumber);
        // You can add a toast message here
    }

    handleActions(event) {
        const policyId = event.currentTarget.dataset.id;
        this.dispatchEvent(new CustomEvent('actionclick', {
            detail: { policyId }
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

    getTrendingIcon(policy) {
        // Logic to determine trending up or down
        return policy.trendingUp ? 'utility:trending_up' : 'utility:trending_down';
    }

    getTrendingClass(policy) {
        return policy.trendingUp ? 'trending-up' : 'trending-down';
    }

    getStageClass(stage) {
        // Map stage to CSS class for background color
        const stageMap = {
            'Renewing': 'stage-renewing',
            'Pending': 'stage-pending',
            'Expired': 'stage-expired',
            'Active': 'stage-active'
        };
        return stageMap[stage] || 'stage-default';
    }
}
