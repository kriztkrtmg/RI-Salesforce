import { LightningElement, api, track } from 'lwc';
import { tagColors } from 'c/renewalPipelineUtilis';

export default class RenewalPipelineQuickFilters extends LightningElement {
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
            label: 'Critical',
            value: 'Critical', 
            color: tagColors['Critical']
        },
        {
            label: 'High Risk',
            value: 'High Risk',
            color: tagColors['High Risk']
        },
        {
            label: 'High Premium Value',
            value: 'High Premium Value',
            color: tagColors['High Premium Value']
        },
        {
            label: 'Post Expiry',
            value: 'Post Expiry',
            color: tagColors['Post Expiry']
        },
        {
            label: 'Cross Sell Opportunities',
            value: 'Cross Sell Opportunities',
            color: tagColors['Cross Sell Opportunities']
        },
        {
            label: 'Expiring Soon',
            value: 'Expiring Soon',
            color: tagColors['Expiring Soon']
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
     * Toggles filter on/off and dispatches filterchange event with new filter value
     */
    handleFilterClick(event) {
        const selectedValue = event.currentTarget.dataset.value;
        let newFilters = [...this._selectedFilters];

        if (newFilters.includes(selectedValue)) {
            // Remove the filter if it's already selected
            newFilters = newFilters.filter(filter => filter !== selectedValue);
        } else {
            // Add the filter if it's not already selected
            newFilters.push(selectedValue);
        }

        const quickFilterEvent = new CustomEvent('quickfilterchange', {
            detail: { filters: newFilters }
        });
        this.dispatchEvent(quickFilterEvent);
    }
}