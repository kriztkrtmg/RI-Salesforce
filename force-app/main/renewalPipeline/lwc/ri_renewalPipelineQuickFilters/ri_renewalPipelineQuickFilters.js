import { LightningElement, api, track } from 'lwc';

export default class RI_RenewalPipelineQuickFilters extends LightningElement {
    @api 
    get selectedQuickFilter() {
        return this._selectedFilters;
    }
    set selectedQuickFilter(value) {
        if (value && typeof value === 'object') {
            // Convert the grouped filters back to a flat array of selected values
            this._selectedFilters = Object.values(value).flat();
        } else {
            this._selectedFilters = Array.isArray(value) ? value : (value ? [value] : []);
        }
        this.updateFilterStyles();
    }

    @track _selectedFilters = [];
    _initialized = false;

    filters = [
        // Stage Filters
        {
            label: 'Renewal Prep',
            value: 'Renewal Prep',
            category: 'Stage',
            color: '#4CAF50'
        },
        {
            label: 'Policy Review',
            value: 'Policy Review',
            category: 'Stage',
            color: '#2196F3'
        },
        {
            label: 'Quoting',
            value: 'Quoting',
            category: 'Stage',
            color: '#FF9800'
        },
        {
            label: 'Proposal',
            value: 'Proposal',
            category: 'Stage',
            color: '#9C27B0'
        },
        {
            label: 'Pending',
            value: 'Pending',
            category: 'Stage',
            color: '#607D8B'
        },
        {
            label: 'Renewed',
            value: 'Renewed',
            category: 'Stage',
            color: '#4CAF50'
        },
        {
            label: 'Lost',
            value: 'Lost',
            category: 'Stage',
            color: '#F44336'
        },
        // Tag Filters
        {
            label: 'On Track',
            value: 'On Track',
            category: 'Tag',
            color: '#4CAF50'
        },
        {
            label: 'Needs Attention',
            value: 'Needs Attention',
            category: 'Tag',
            color: '#FF9800'
        },
        {
            label: 'Late',
            value: 'Late',
            category: 'Tag',
            color: '#F44336'
        },
        // Risk Flag Filters
        {
            label: 'Carrier Non Renewal',
            value: 'Carrier Non Renewal',
            category: 'Risk Flag',
            color: '#F44336'
        },
        {
            label: 'Multiple Claims',
            value: 'Multiple Claims',
            category: 'Risk Flag',
            color: '#FF9800'
        },
        {
            label: 'Price Increase',
            value: 'Price Increase',
            category: 'Risk Flag',
            color: '#FF9800'
        },
        {
            label: 'High Premium Value',
            value: 'High Premium Value',
            category: 'Risk Flag',
            color: '#2196F3'
        },
        // Risk Category Filters
        {
            label: 'Critical',
            value: 'Critical',
            category: 'Risk Category',
            color: '#F44336'
        },
        {
            label: 'High',
            value: 'High',
            category: 'Risk Category',
            color: '#FF9800'
        },
        {
            label: 'Moderate',
            value: 'Moderate',
            category: 'Risk Category',
            color: '#2196F3'
        },
        {
            label: 'Low',
            value: 'Low',
            category: 'Risk Category',
            color: '#4CAF50'
        }
    ];

    get groupedFilters() {
        const groups = {};
        this.filters.forEach(filter => {
            if (!groups[filter.category]) {
                groups[filter.category] = [];
            }
            groups[filter.category].push({
                ...filter,
                style: this._selectedFilters.includes(filter.value) 
                    ? `background-color: ${filter.color}; color: white;` 
                    : ''
            });
        });
        return Object.entries(groups).map(([key, value]) => ({
            key,
            value
        }));
    }

    updateFilterStyles() {
        // Force a refresh of the filter styles
        this._selectedFilters = [...this._selectedFilters];
    }

    handleFilterClick(event) {
        const selectedValue = event.currentTarget.dataset.value;
        let newFilters = [...this._selectedFilters];

        if (newFilters.includes(selectedValue)) {
            newFilters = newFilters.filter(filter => filter !== selectedValue);
        } else {
            newFilters.push(selectedValue);
        }

        this._selectedFilters = newFilters;
        
        // Group selected filters by category
        const groupedSelectedFilters = this.filters
            .filter(filter => newFilters.includes(filter.value))
            .reduce((acc, filter) => {
                if (!acc[filter.category]) {
                    acc[filter.category] = [];
                }
                acc[filter.category].push(filter.value);
                return acc;
            }, {});

        const quickFilterEvent = new CustomEvent('quickfilterchange', {
            detail: { 
                filters: groupedSelectedFilters
            }
        });
        this.dispatchEvent(quickFilterEvent);
    }

    // Ensure default selected filters are applied on first render
    renderedCallback() {
        if (!this._initialized && this.selectedQuickFilter && this._selectedFilters.length === 0) {
            if (typeof this.selectedQuickFilter === 'object') {
                this._selectedFilters = Object.values(this.selectedQuickFilter).flat();
            } else if (Array.isArray(this.selectedQuickFilter)) {
                this._selectedFilters = this.selectedQuickFilter;
            }
            this._initialized = true;
            this.updateFilterStyles();
        }
    }
}