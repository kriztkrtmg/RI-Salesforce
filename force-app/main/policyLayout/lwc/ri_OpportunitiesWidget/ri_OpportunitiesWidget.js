import { LightningElement, api, track } from 'lwc';
import { 
    getStatusTag, 
    formatPolicyTypeWithAddress,
    getProspectiveOpportunities, 
    getRemarketOpportunities, 
    getOpportunityCounts,
    getEffectiveText
} from 'c/policyUtils';

/**
 * Opportunities Widget Component
 * Displays Prospective and Remarket opportunities with dynamic counts
 * Implements sorting based on effective date for both categories
 */
export default class RiOpportunitiesWidget extends LightningElement {
    @api recordId; // Current Policy Id
    @api accountId; // Account Id for adding new opportunities
    @track prospectiveOpportunities = [];
    @track remarketOpportunities = [];
    @track displayedOpportunities = [];
    @track activeTab = 'remarket'; // 'remarket' or 'prospective'
    @track showAll = false;
    
    _allOpportunities = [];

    /**
     * Public API to set opportunities data
     */
    @api
    set opportunities(value) {
        this._allOpportunities = value || [];
        this.processOpportunities();
    }

    get opportunities() {
        return this._allOpportunities;
    }

    /**
     * Process and categorize opportunities
     */
    processOpportunities() {
        // Get prospective and remarket opportunities using sorting utilities
        this.prospectiveOpportunities = getProspectiveOpportunities(this._allOpportunities).map(opp => this.enrichOpportunityDisplay(opp));
        this.remarketOpportunities = getRemarketOpportunities(this._allOpportunities).map(opp => this.enrichOpportunityDisplay(opp));
        
        // Update displayed opportunities based on active tab
        this.updateDisplayedOpportunities();
    }

    /**
     * Enriches opportunity display with formatted data
     */
    enrichOpportunityDisplay(opportunity) {
        const statusTag = getStatusTag(opportunity.status);
        const crossSellTag = opportunity.crossSell ? { label: 'Cross-Sell', bgColor: '#FCE4EC', textColor: '#C2185B' } : null;
        
        return {
            ...opportunity,
            displayPolicyType: formatPolicyTypeWithAddress(opportunity.policyType, opportunity.riskAddressStreet),
            statusTag: statusTag,
            statusTagStyle: `background-color: ${statusTag.bgColor}; color: ${statusTag.textColor};`,
            effectiveText: getEffectiveText(opportunity.effectiveDate),
            crossSellTag: crossSellTag,
            crossSellTagStyle: crossSellTag ? `background-color: ${crossSellTag.bgColor}; color: ${crossSellTag.textColor};` : null
        };
    }

    /**
     * Updates displayed opportunities based on active tab and showAll flag
     */
    updateDisplayedOpportunities() {
        let opportunitiesToShow = this.activeTab === 'remarket' ? this.remarketOpportunities : this.prospectiveOpportunities;
        
        if (this.showAll) {
            this.displayedOpportunities = opportunitiesToShow;
        } else {
            this.displayedOpportunities = opportunitiesToShow.slice(0, 2);
        }
    }

    /**
     * Computed property for prospective count
     */
    get prospectiveCount() {
        return this.prospectiveOpportunities.length;
    }

    /**
     * Computed property for remarket count
     */
    get remarketCount() {
        return this.remarketOpportunities.length;
    }

    /**
     * Computed property for total count
     */
    get totalCount() {
        return this.prospectiveCount + this.remarketCount;
    }

    /**
     * Computed property for remarket tab class
     */
    get remarketTabClass() {
        return this.activeTab === 'remarket' ? 'tab active' : 'tab';
    }

    /**
     * Computed property for prospective tab class
     */
    get prospectiveTabClass() {
        return this.activeTab === 'prospective' ? 'tab active' : 'tab';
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
        const currentList = this.activeTab === 'remarket' ? this.remarketOpportunities : this.prospectiveOpportunities;
        return currentList.length > 2;
    }

    /**
     * Computed property to check if there are opportunities to display
     */
    get hasOpportunities() {
        return this.displayedOpportunities.length > 0;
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
     * Handle remarket tab click
     */
    handleRemarketTabClick() {
        if (this.activeTab !== 'remarket') {
            this.activeTab = 'remarket';
            this.showAll = false;
            this.updateDisplayedOpportunities();
        }
    }

    /**
     * Handle prospective tab click
     */
    handleProspectiveTabClick() {
        if (this.activeTab !== 'prospective') {
            this.activeTab = 'prospective';
            this.showAll = false;
            this.updateDisplayedOpportunities();
        }
    }

    /**
     * Handle view more/less click
     */
    handleViewMoreClick() {
        this.showAll = !this.showAll;
        this.updateDisplayedOpportunities();
    }

    /**
     * Handle opportunity type click - navigate to opportunity
     */
    handleOpportunityTypeClick(event) {
        const opportunityId = event.currentTarget.dataset.opportunityId;
        if (opportunityId) {
            window.open(`/${opportunityId}`, '_blank');
        }
    }

    /**
     * Handle add opportunity click
     */
    handleAddOpportunityClick() {
        // Dispatch event to parent component
        this.dispatchEvent(new CustomEvent('addopportunity'));
    }
}

