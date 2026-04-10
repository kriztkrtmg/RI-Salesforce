/**
 * @description       : Quick filters component for the Cancellation Pipeline
 * @author            : Kishan
 * @group             : Cancellation Pipeline
 * @last modified on  : 09-27-2025
 * @last modified by  : Arijeet
 **/
import { LightningElement, api, track } from 'lwc';
import { filterColors } from 'c/cancellationPipelineUtils';

export default class CancellationPipelineQuickFilters extends LightningElement {
    @api
    get selectedQuickFilter() {
        return this._selectedFilters;
    }
    set selectedQuickFilter(value) {
        console.log('selectedQuickFilter setter called with:', value);
        if (value && typeof value === 'object') {
            // Convert the grouped filters back to a flat array of selected values
            this._selectedFilters = Object.values(value).flat();
            console.log('Flattened filters:', this._selectedFilters);
        } else {
            this._selectedFilters = Array.isArray(value)
                ? value
                : value
                  ? [value]
                  : [];
        }
        this.updateFilterStyles();
    }

    @track _selectedFilters = [];
    _initialized = false;
    @api isCollapsed;
    @api counterData;

    filters = [
        // Type Filters
        {
            label: 'Non-Payment',
            value: 'Non-Payment',
            category: 'Type',
            color: filterColors.type['Non-Payment'].bg,
            textColor: filterColors.type['Non-Payment'].text,
        },
        {
            label: 'Underwriting',
            value: 'Underwriting',
            category: 'Type',
            color: filterColors.type['Underwriting'].bg,
            textColor: filterColors.type['Underwriting'].text,
        },
        {
            label: 'Insured Request',
            value: 'Insured Request',
            category: 'Type',
            color: filterColors.type['Insured Request'].bg,
            textColor: filterColors.type['Insured Request'].text,
        },
        {
            label: 'AOR / BOR',
            value: 'AOR / BOR',
            category: 'Type',
            color: filterColors.type['AOR / BOR'].bg,
            textColor: filterColors.type['AOR / BOR'].text,
        },
        {
            label: 'Others',
            value: 'Others',
            category: 'Type',
            color: filterColors.type['Others'].bg,
            textColor: filterColors.type['Others'].text,
        },
        // Tag Filters
        {
            label: 'Not Started',
            value: 'Not Started',
            category: 'Tag',
            color: filterColors.tag['Not Started'].bg,
            textColor: filterColors.tag['Not Started'].text,
        },
        {
            label: 'In Progress',
            value: 'In Progress',
            category: 'Tag',
            color: filterColors.tag['In Progress'].bg,
            textColor: filterColors.tag['In Progress'].text,
        },
        {
            label: 'Saved',
            value: 'Saved',
            category: 'Tag',
            color: filterColors.tag['Saved'].bg,
            textColor: filterColors.tag['Saved'].text,
        },
        {
            label: 'Lost',
            value: 'Lost',
            category: 'Tag',
            color: filterColors.tag['Lost'].bg,
            textColor: filterColors.tag['Lost'].text,
        },
        // Client Tier Filters
        {
            label: 'Diamond',
            value: 'Diamond',
            category: 'Client Tier',
            color: filterColors.clientTier['Diamond'].bg,
            textColor: filterColors.clientTier['Diamond'].text,
        },
        {
            label: 'Platinum',
            value: 'Platinum',
            category: 'Client Tier',
            color: filterColors.clientTier['Platinum'].bg,
            textColor: filterColors.clientTier['Platinum'].text,
        },
        {
            label: 'Gold',
            value: 'Gold',
            category: 'Client Tier',
            color: filterColors.clientTier['Gold'].bg,
            textColor: filterColors.clientTier['Gold'].text,
        },
        {
            label: 'Silver',
            value: 'Silver',
            category: 'Client Tier',
            color: filterColors.clientTier['Silver'].bg,
            textColor: filterColors.clientTier['Silver'].text,
        },
        // Cancellation Date Filters
        {
            label: 'Last 30 Days',
            value: 'Last 30 Days',
            category: 'Cancellation Date',
            color: filterColors.cancellationDate['Last 30 Days'].bg,
            textColor: filterColors.cancellationDate['Last 30 Days'].text,
        },
        {
            label: 'Last 7 Days',
            value: 'Last 7 Days',
            category: 'Cancellation Date',
            color: filterColors.cancellationDate['Last 7 Days'].bg,
            textColor: filterColors.cancellationDate['Last 7 Days'].text,
        },
        {
            label: 'Next 7 Days',
            value: 'Next 7 Days',
            category: 'Cancellation Date',
            color: filterColors.cancellationDate['Next 7 Days'].bg,
            textColor: filterColors.cancellationDate['Next 7 Days'].text,
        },
        {
            label: 'Next 30 Days',
            value: 'Next 30 Days',
            category: 'Cancellation Date',
            color: filterColors.cancellationDate['Next 30 Days'].bg,
            textColor: filterColors.cancellationDate['Next 30 Days'].text,
        },
        // Term Filters
        {
            label: 'NB - First 90 days',
            value: 'NB - First 90 days',
            category: 'Term',
            color: filterColors.term['NB - First 90 days'].bg,
            textColor: filterColors.term['NB - First 90 days'].text,
        },
        {
            label: 'Renewal - First 90 days',
            value: 'Renewal - First 90 days',
            category: 'Term',
            color: filterColors.term['Renewal - First 90 days'].bg,
            textColor: filterColors.term['Renewal - First 90 days'].text,
        },
        // Pay Mode Filters
        {
            label: 'Manual',
            value: 'Manual',
            category: 'Pay Mode',
            color: filterColors.paymode['Manual'].bg,
            textColor: filterColors.paymode['Manual'].text,
        },
        {
            label: 'Autopay',
            value: 'Autopay',
            category: 'Pay Mode',
            color: filterColors.paymode['Autopay'].bg,
            textColor: filterColors.paymode['Autopay'].text,
        },
    ];

    get groupedFilters() {
        const groups = {};
        this.filters.forEach((filter) => {
            if (!groups[filter.category]) {
                groups[filter.category] = [];
            }
            groups[filter.category].push({
                ...filter,
                style: this._selectedFilters.includes(filter.value)
                    ? `background-color: ${filter.color}; color: ${filter.textColor || 'white'};`
                    : '',
            });
        });
        return Object.entries(groups).map(([key, value]) => ({
            key,
            value,
        }));
    }

    get hasSelectedFilters() {
        return this._selectedFilters.length > 0;
    }

    get selectedFiltersWithStyles() {
        return this.filters
            .filter((filter) => this._selectedFilters.includes(filter.value))
            .map((filter) => ({
                ...filter,
                label: filter.label,
                chipStyle: `background-color: ${filter.color}; color: ${filter.textColor || 'white'};`,
            }));
    }

    get formattedTotalPremium() {
        const premium = this.counterData?.pendingCancellationPremiumTotal || 0;
        return premium.toLocaleString('en-US', {
            style: 'currency',
            currency: 'USD',
        });
    }

    get totalCancellationPolicies() {
        return this.counterData?.pendingCancellationPolicyCount || 0;
    }

    updateFilterStyles() {
        // Force a refresh of the filter styles
        this._selectedFilters = [...this._selectedFilters];
    }

    handleFilterClick(event) {
        const selectedValue = event.currentTarget.dataset.value;
        let newFilters = [...this._selectedFilters];

        const clickedFilter = this.filters.find(
            (filter) => filter.value === selectedValue
        );
        const isCancellationDate =
            clickedFilter && clickedFilter.category === 'Cancellation Date';
        const isTerm = clickedFilter && clickedFilter.category === 'Term';

        console.log(
            'Filter clicked:',
            selectedValue,
            'Current filters:',
            newFilters
        );

        if (newFilters.includes(selectedValue)) {
            // Remove the filter
            newFilters = newFilters.filter(
                (filter) => filter !== selectedValue
            );
        } else {
            if (isCancellationDate) {
                // Remove any other Cancellation Date filters (only one at a time)
                newFilters = newFilters.filter((filterValue) => {
                    const filterObj = this.filters.find(
                        (f) => f.value === filterValue
                    );
                    return !(
                        filterObj && filterObj.category === 'Cancellation Date'
                    );
                });
            }
            if (isTerm) {
                // Remove any other Term filters (only one at a time)
                newFilters = newFilters.filter((filterValue) => {
                    const filterObj = this.filters.find(
                        (f) => f.value === filterValue
                    );
                    return !(filterObj && filterObj.category === 'Term');
                });
            }
            newFilters.push(selectedValue);
        }

        this._selectedFilters = newFilters;
        console.log('New filters after click:', newFilters);

        // Group selected filters by category
        const groupedSelectedFilters = this.filters
            .filter((filter) => newFilters.includes(filter.value))
            .reduce((acc, filter) => {
                if (!acc[filter.category]) {
                    acc[filter.category] = [];
                }
                acc[filter.category].push(filter.value);
                return acc;
            }, {});

        console.log(
            'Grouped filters being dispatched:',
            groupedSelectedFilters
        );

        const quickFilterEvent = new CustomEvent('quickfilterchange', {
            detail: {
                filters: groupedSelectedFilters,
            },
        });
        this.dispatchEvent(quickFilterEvent);
    }

    // Ensure default selected filters are applied on first render
    connectedCallback() {
        console.log(
            'Quick filters connected, selectedQuickFilter:',
            this.selectedQuickFilter
        );
    }

    renderedCallback() {
        if (
            !this._initialized &&
            this.selectedQuickFilter &&
            this._selectedFilters.length === 0
        ) {
            console.log(
                'Initializing filters in renderedCallback with:',
                this.selectedQuickFilter
            );
            if (typeof this.selectedQuickFilter === 'object') {
                this._selectedFilters = Object.values(
                    this.selectedQuickFilter
                ).flat();
            } else if (Array.isArray(this.selectedQuickFilter)) {
                this._selectedFilters = this.selectedQuickFilter;
            }
            this._initialized = true;
            this.updateFilterStyles();
            console.log('Initialized _selectedFilters:', this._selectedFilters);

            // Don't dispatch event here - parent already has the filters
            // The initial load will use filters.quickFilters directly
        }
    }
}
