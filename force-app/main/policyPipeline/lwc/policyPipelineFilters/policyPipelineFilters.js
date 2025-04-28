import { LightningElement, api } from 'lwc';
import { tagColors } from 'c/policyPipelineUtils';

export default class PolicyPipelineFilters extends LightningElement {
    @api selectedFilter;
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

    get filterButtons() {
        return this.filters.map(filter => ({
            ...filter,
            style: this.selectedFilter === filter.value 
                ? `background-color: ${filter.color}; color: white;` 
                : ''
        }));
    }

    handleFilterClick(event) {
        const selectedValue = event.currentTarget.dataset.value;
        const newFilter = this.selectedFilter === selectedValue ? null : selectedValue;
        
        const filterEvent = new CustomEvent('filterchange', {
            detail: { filter: newFilter }
        });
        this.dispatchEvent(filterEvent);
    }
} 