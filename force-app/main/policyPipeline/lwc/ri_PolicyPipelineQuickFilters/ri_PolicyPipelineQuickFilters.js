import { LightningElement, api, track } from 'lwc';
import { tagColors, statusColors } from 'c/ri_PolicyPipelineUtils';
import toolTip from '@salesforce/resourceUrl/RI_ToolTip';

export default class Ri_PolicyPipelineQuickFilters extends LightningElement {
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
    @api isCollapsed;

    connectedCallback() {
        console.log('totalOpportunities', JSON.stringify(this.totalOpportunities));
        console.table('totalOpportunities', this.totalOpportunities);
    }

    get selectedFiltersDetails() {
        return this.filters.filter(f => this._selectedFilters.includes(f.value));
    }
      
    get hasNoSelectedFilters() {
        return this._selectedFilters.length === 0;
    }

    get selectedFiltersWithStyles() {
        return this.selectedFiltersDetails.map(filter => ({
            ...filter,
            label: filter.count > 0 ? `${filter.label} | ${filter.count}` : filter.label,
            chipStyle: `background-color: ${filter.color.bg}; color: ${filter.color.text};`
        }));
    }

    get formattedTotalPremium() {
        const premium = this.totalOpportunities?.totalPremium || 0;
        return premium.toLocaleString('en-US', { style: 'currency', currency: 'USD' });
    }
    
    get filters() {
        const tagCounts = this.totalOpportunities?.tagCounts || {};
        
        return [
            // Tag Filters
            {
                label: 'Fresh',
                value: 'Fresh',
                category: 'Tag',
                color: tagColors['Fresh'],
                count: tagCounts['Fresh'] || 0
            },
            {
                label: 'Cross-sell',
                value: 'Cross-sell',
                category: 'Tag',
                color: tagColors['Cross-sell'],
                count: tagCounts['Cross-sell'] || 0
            },
            {
                label: 'Follow-up',
                value: 'Follow-up',
                category: 'Tag',
                color: tagColors['Follow-up'],
                count: tagCounts['Follow-up'] || 0
            },
            {
                label: 'Win-back',
                value: 'Win-back',
                category: 'Tag',
                color: tagColors['Win-back'],
                count: tagCounts['Win-back'] || 0
            },
            {
                label: 'Late',
                value: 'Late',
                category: 'Tag',
                color: tagColors['Late'],
                count: tagCounts['Late'] || 0
            },
            {
                label: 'Recently Sold',
                value: 'Recently Sold',
                category: 'Tag',
                color: tagColors['Recently Sold'],
                count: tagCounts['Recently Sold'] || 0
            },
            // Status Filters
            {
                label: 'Pre-Qualification',
                value: 'Pre-Qualification',
                category: 'Status',
                color: statusColors['Pre-Qualification'],
                count: 0 // Status counts would need to be added to the Apex method
            },
            {
                label: 'Quoting',
                value: 'Quoting',
                category: 'Status',
                color: statusColors['Quoting'],
                count: 0
            },
            {
                label: 'Submission to Carrier(s)',
                value: 'Submission to Carrier(s)',
                category: 'Status',
                color: statusColors['Submission to Carrier(s)'],
                count: 0
            },
            {
                label: 'Proposal',
                value: 'Proposal',
                category: 'Status',
                color: statusColors['Proposal'],
                count: 0
            },
            {
                label: 'Pending',
                value: 'Pending',
                category: 'Status',
                color: statusColors['Pending'],
                count: 0
            },
        ];
    }

    get groupedFilters() {
        const groups = {};
        this.filters.forEach(filter => {
            if (!groups[filter.category]) {
                groups[filter.category] = [];
            }
            groups[filter.category].push({
                ...filter,
                displayLabel: filter.count > 0 ? `${filter.label} (${filter.count})` : filter.label,
                style: this._selectedFilters.includes(filter.value) 
                    ? `background-color: ${filter.color.bg}; color: ${filter.color.text};` 
                    : ''
            });
        });
        return Object.entries(groups).map(([key, value]) => ({
            key,
            value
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
        
        this._selectedFilters = newFilters;
        
        // Separate tag and status filters
        const tagFilters = this.filters
            .filter(filter => filter.category === 'Tag' && newFilters.includes(filter.value))
            .map(filter => filter.value);
        
        const statusFilters = this.filters
            .filter(filter => filter.category === 'Status' && newFilters.includes(filter.value))
            .map(filter => filter.value);
        
        const quickFilterEvent = new CustomEvent('quickfilterchange', {
            detail: { 
                tagFilter: tagFilters,
                statusFilter: statusFilters
            }
        });
        this.dispatchEvent(quickFilterEvent);
    }


}