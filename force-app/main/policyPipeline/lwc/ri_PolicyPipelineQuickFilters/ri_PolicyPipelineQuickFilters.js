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
    
    get filters() {
        return [
            // Tag Filters
            {
                label: 'Fresh',
                value: 'Fresh',
                category: 'Tag',
                color: tagColors['Fresh'],
            },
            {
                label: 'Cross-sell',
                value: 'Cross-sell',
                category: 'Tag',
                color: tagColors['Cross-sell'], 
            },
            {
                label: 'Follow-up',
                value: 'Follow-up',
                category: 'Tag',
                color: tagColors['Follow-up'],
            },
            {
                label: 'Win-back',
                value: 'Win-back',
                category: 'Tag',
                color: tagColors['Win-back'],
            },
            {
                label: 'Late',
                value: 'Late',
                category: 'Tag',
                color: tagColors['Late'],
            },
            // Status Filters
            {
                label: 'Pre-Qualification',
                value: 'Pre-Qualification',
                category: 'Status',
                color: statusColors['Pre-Qualification'],
            },
            {
                label: 'Quoting',
                value: 'Quoting',
                category: 'Status',
                color: statusColors['Quoting'],
            },
            {
                label: 'Submission to Carrier(s)',
                value: 'Submission to Carrier(s)',
                category: 'Status',
                color: statusColors['Submission to Carrier(s)'],
            },
            {
                label: 'Proposal',
                value: 'Proposal',
                category: 'Status',
                color: statusColors['Proposal'],
            },
            {
                label: 'Pending',
                value: 'Pending',
                category: 'Status',
                color: statusColors['Pending'],
            },
            {
                label: 'Not Written (Not Sold)',
                value: 'Not Written (Not Sold)',
                category: 'Status',
                color: statusColors['Not Written (Not Sold)'],
            }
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