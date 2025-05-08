import { LightningElement, api, track } from 'lwc';
import { tagColors } from 'c/policyPipelineUtils';

export default class PolicyPipelineQuickFilters extends LightningElement {
    @api 
    get selectedQuickFilter() {
        return this._selectedFilters;
    }
    set selectedQuickFilter(value) {
        // Handle both array and single string values for backward compatibility
        this._selectedFilters = Array.isArray(value) ? value : (value ? [value] : []);
    }
    
    @track _selectedFilters = [];
    
    filters = [
        {
            label: 'Fresh',
            value: 'Fresh', 
            color: tagColors['Fresh']
        },
        {
            label: 'Cross-sell',
            value: 'Cross-sell',
            color: tagColors['Cross-sell']
        },
        {
            label: 'Win-back',
            value: 'Win-back',
            color: tagColors['Win-back']
        },
        {
            label: 'Late',
            value: 'Late',
            color: tagColors['Late']
        },
        {
            label: 'Follow-up',
            value: 'Follow-up',
            color: tagColors['Follow-up']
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