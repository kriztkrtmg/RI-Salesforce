import { LightningElement, api, track } from 'lwc';
import { tagColors } from 'c/policyPipelineUtils';
import toolTip from '@salesforce/resourceUrl/RI_ToolTip';

export default class PolicyPipelineQuickFilters extends LightningElement {
    @api 
    get selectedQuickFilter() {
        return this._selectedFilters;
    }
    set selectedQuickFilter(value) {
        // Handle both array and single string values for backward compatibility
        this._selectedFilters = Array.isArray(value) ? value : (value ? [value] : []);
    }

    toolTip = toolTip;
    @track _selectedFilters = [];
    @api totalOpportunities;

    connectedCallback() {
        console.log('totalOpportunities', JSON.stringify(this.totalOpportunities));
        console.log('tagCounts', JSON.stringify(this.totalOpportunities.tagCounts));
    }

    get totalOpportunitiesCount () {
        return this.totalOpportunities.totalOpportunities ? this.totalOpportunities.totalOpportunities : 0;
    }

    get totalOpportunitiesPremium () {
        return '$' + this.totalOpportunities.totalPremium ? this.totalOpportunities.totalPremium : 0;
    }
    
    filters = [
        {
            label: 'Fresh',
            value: 'Fresh', 
            color: tagColors['Fresh'],
            count: this.totalOpportunities.tagCounts['Fresh']
        },
        {
            label: 'Cross-sell',
            value: 'Cross-sell',
            color: tagColors['Cross-sell'],
            count: this.totalOpportunities.tagCounts['Cross-sell']
        },
        {
            label: 'Follow-up',
            value: 'Follow-up',
            color: tagColors['Follow-up'],
            count: this.totalOpportunities.tagCounts['Follow-up']
        },
        {
            label: 'Win-back',
            value: 'Win-back',
            color: tagColors['Win-back'],
            count: this.totalOpportunities.tagCounts['Win-back']
        },
        {
            label: 'Late',
            value: 'Late',
            color: tagColors['Late'],
            count: this.totalOpportunities.tagCounts['Late']
        }
    ];

    /**
     * @description Getter that returns filter buttons with styling based on selection state
     * @returns {Array} Array of filter objects with added style property
     */
    get filterButtons() {
        return this.filters.map(filter => ({
            ...filter,
            style: this._selectedFilters.includes(filter.value) 
                ? `background-color: ${filter.color}; color: white;` 
                : ''
        }));
    }

    /**
     * @description Handles filter button click events
     * @param {Event} event - Click event from filter button
     * Toggles filter on/off and dispatches quickfilterchange event with new filter values
     */
    handleFilterClick(event) {
        const selectedValue = event.currentTarget.dataset.value;
        let newFilters = [...this._selectedFilters];
        
        if (newFilters.includes(selectedValue)) {
            // Remove filter if already selected
            newFilters = newFilters.filter(filter => filter !== selectedValue);
        } else {
            // Add filter if not already selected
            newFilters.push(selectedValue);
        }
        
        const quickFilterEvent = new CustomEvent('quickfilterchange', {
            detail: { filter: newFilters }
        });
        this.dispatchEvent(quickFilterEvent);
    }
} 