import { LightningElement, api, track } from 'lwc';
import { tagColors } from 'c/cancellationPipelineUtils';

export default class CancellationPipelineQuickFilters extends LightningElement {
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
            label: 'Early Cancellation',
            value: 'Early Cancellation', 
            color: tagColors['Early Cancellation']
        },
        {
            label: 'Notice Received',
            value: 'Notice Received', 
            color: tagColors['Notice Received']
        },
        {
            label: 'Engaging',
            value: 'Engaging',
            color: tagColors['Engaging']
        },
        {
            label: 'Cancelled',
            value: 'Cancelled',
            color: tagColors['Cancelled']
        },
        {
            label: 'Saved',
            value: 'Saved',
            color: tagColors['Saved']
        },
        {
            label: 'Lost',
            value: 'Lost',
            color: tagColors['Lost']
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