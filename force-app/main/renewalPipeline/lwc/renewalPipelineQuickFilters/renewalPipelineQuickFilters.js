import { LightningElement, api } from 'lwc';
import { tagColors } from 'c/renewalPipelineUtilis';

export default class RenewalPipelineQuickFilters extends LightningElement {
    @api selectedFilter;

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
            style: this.selectedFilter === filter.value 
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
        const newFilter = this.selectedFilter === selectedValue ? null : selectedValue;

        const filterEvent = new CustomEvent('filterchange', {
            detail: { filter: newFilter }
        });
        this.dispatchEvent(filterEvent);
    }
}