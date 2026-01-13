import { LightningElement, api, track } from 'lwc';
import { 
    getStatusTag, 
    formatPolicyTypeWithAddress,
    getActivePolicies, 
    getCancelledPolicies, 
    getPolicyCounts,
    getExpirationText, 
    getCancellationText, 
    getPendingCancellationText,
    getEffectiveText
} from 'c/policyUtils';

/**
 * Policies Widget Component
 * Displays Active and Cancelled policies with dynamic counts
 * Implements sorting based on:
 * 1. Pending Cancellation (nearest cancellation date at top)
 * 2. Expiration Date (nearest expiring date at top)
 * 3. Non-Renewed Policy
 * Cancelled policies sorted by nearest cancellation date at top
 */
export default class RiPoliciesWidget extends LightningElement {
    @api recordId; // Current Policy Id
    @track activePolicies = [];
    @track cancelledPolicies = [];
    @track displayedPolicies = [];
    @track activeTab = 'active'; // 'active' or 'cancelled'
    @track showAll = false;
    
    _allPolicies = [];

    /**
     * Public API to set policies data
     */
    @api
    set policies(value) {
        this._allPolicies = value || [];
        this.processPolicies();
    }

    get policies() {
        return this._allPolicies;
    }

    /**
     * Process and categorize policies
     */
    processPolicies() {
        // Get active and cancelled policies using sorting utilities
        this.activePolicies = getActivePolicies(this._allPolicies).map(policy => this.enrichPolicyDisplay(policy));
        this.cancelledPolicies = getCancelledPolicies(this._allPolicies).map(policy => this.enrichPolicyDisplay(policy));
        
        // Update displayed policies based on active tab
        this.updateDisplayedPolicies();
    }

    /**
     * Enriches policy display with formatted data
     */
    enrichPolicyDisplay(policy) {
        const statusTag = getStatusTag(policy.status);
        const isCancelled = policy.status === 'Cancelled' || 
                           policy.status === 'Flat Cancelled' || 
                           policy.status === 'Pending Cancellation';
        const isNonRenewed = policy.status === 'Non-Renewed';
        const isRemarket = policy.status === 'Remarket';
        
        let dateText = '';
        if (isCancelled) {
            if (policy.cancellationDate) {
                if (policy.status === 'Pending Cancellation') {
                    dateText = getPendingCancellationText(policy.cancellationDate);
                } else {
                    dateText = getCancellationText(policy.cancellationDate);
                }
            } else if (policy.expirationDate) {
                dateText = getExpirationText(policy.expirationDate);
            }
        } else if (isRemarket) {
            dateText = getEffectiveText(policy.effectiveDate);
        } else if (isNonRenewed) {
            dateText = getExpirationText(policy.expirationDate);
        } else {
            dateText = getExpirationText(policy.expirationDate);
        }
        
        return {
            ...policy,
            displayPolicyType: formatPolicyTypeWithAddress(policy.policyType, policy.riskAddressStreet),
            statusTag: statusTag,
            statusTagStyle: `background-color: ${statusTag.bgColor}; color: ${statusTag.textColor};`,
            dateText: dateText
        };
    }

    /**
     * Updates displayed policies based on active tab and showAll flag
     */
    updateDisplayedPolicies() {
        let policiesToShow = this.activeTab === 'active' ? this.activePolicies : this.cancelledPolicies;
        
        if (this.showAll) {
            this.displayedPolicies = policiesToShow;
        } else {
            this.displayedPolicies = policiesToShow.slice(0, 2);
        }
    }

    /**
     * Computed property for active count
     */
    get activeCount() {
        return this.activePolicies.length;
    }

    /**
     * Computed property for cancelled count
     */
    get cancelledCount() {
        return this.cancelledPolicies.length;
    }

    /**
     * Computed property for active tab class
     */
    get activeTabClass() {
        return this.activeTab === 'active' ? 'tab active' : 'tab';
    }

    /**
     * Computed property for cancelled tab class
     */
    get cancelledTabClass() {
        return this.activeTab === 'cancelled' ? 'tab active' : 'tab';
    }

    /**
     * Computed property for view more text
     */
    get viewMoreText() {
        return this.showAll ? 'Show less' : 'View more';
    }

    /**
     * Computed property to check if there are more items to show
     */
    get hasMoreItems() {
        const currentList = this.activeTab === 'active' ? this.activePolicies : this.cancelledPolicies;
        return currentList.length > 2;
    }

    /**
     * Computed property to check if there are policies to display
     */
    get hasPolicies() {
        return this.displayedPolicies.length > 0;
    }

    /**
     * Empty state message based on active tab
     */
    get emptyStateMessage() {
        if (this.activeTab === 'active') {
            return 'No Active Policies Found';
        } else {
            return 'No Cancelled Policies Found';
        }
    }

    /**
     * Computed property for card body class
     */
    get cardBodyClass() {
        let classes = 'slds-card__body slds-card__body_inner';
        if (this.showAll && this.hasMoreItems) {
            classes += ' scrollable-list';
        }
        return classes;
    }

    /**
     * Handle active tab click
     */
    handleActiveTabClick() {
        if (this.activeTab !== 'active') {
            this.activeTab = 'active';
            this.showAll = false;
            this.updateDisplayedPolicies();
        }
    }

    /**
     * Handle cancelled tab click
     */
    handleCancelledTabClick() {
        if (this.activeTab !== 'cancelled') {
            this.activeTab = 'cancelled';
            this.showAll = false;
            this.updateDisplayedPolicies();
        }
    }

    /**
     * Handle view more/less click
     */
    handleViewMoreClick() {
        this.showAll = !this.showAll;
        this.updateDisplayedPolicies();
    }

    /**
     * Handle policy type click - navigate to policy
     */
    handlePolicyTypeClick(event) {
        const policyId = event.currentTarget.dataset.policyId;
        if (policyId) {
            window.open(`/${policyId}`, '_blank');
        }
    }

    /**
     * Get total count for display in header
     */
    get totalCount() {
        return this.activePolicies.length + this.cancelledPolicies.length;
    }
}

