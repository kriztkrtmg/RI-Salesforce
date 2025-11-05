/**
 * @description       : Quick filters component for the Renewal Pipeline
 * @author            : Sumee
 * @group             :
 * @last modified on  : 09-26-2025
 * @last modified by  : Arijeet
**/
import { LightningElement, api, track } from 'lwc';
import { stageColors, tagColors, riskFlagColors, tierColors } from 'c/ri_renewalPipelineUtils';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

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
    @track _openDropdowns = []; // Track which dropdowns are open
    _initialized = false;
    @api isCollapsed;
    @api counterData;

    filters = [
        // Stage Filters
        {
            label: 'Renewal Prep',
            value: 'Renewal Prep',
            category: 'Stage',
            color: stageColors['Renewal Prep'].bg,
            textColor: stageColors['Renewal Prep'].text
        },
        {
            label: 'Policy Review',
            value: 'Policy Review',
            category: 'Stage',
            color: stageColors['Policy Review'].bg,
            textColor: stageColors['Policy Review'].text
        },
        {
            label: 'Quoting',
            value: 'Quoting',
            category: 'Stage',
            color: stageColors['Quoting'].bg,
            textColor: stageColors['Quoting'].text
        },
        {
            label: 'Proposal',
            value: 'Proposal',
            category: 'Stage',
            color: stageColors['Proposal'].bg,
            textColor: stageColors['Proposal'].text
        },
        {
            label: 'Pending',
            value: 'Pending',
            category: 'Stage',
            color: stageColors['Pending'].bg,
            textColor: stageColors['Pending'].text
        },
        {
            label: 'Renewed',
            value: 'Renewed',
            category: 'Stage',
            color: stageColors['Renewed'].bg,
            textColor: stageColors['Renewed'].text
        },
        {
            label: 'Lost',
            value: 'Lost',
            category: 'Stage',
            color: stageColors['Lost'].bg,
            textColor: stageColors['Lost'].text
        },
        {
            label: 'Non-Renewed',
            value: 'Non-Renewed',
            category: 'Stage',
            color: stageColors['Non-Renewed'].bg,
            textColor: stageColors['Non-Renewed'].text
        },
        // Tag Filters
        // {
        //     label: 'On Track',
        //     value: 'On Track',
        //     category: 'Tag',
        //     color: tagColors['On Track'].bg,
        //     textColor: tagColors['On Track'].text
        // },
        // {
        //     label: 'Needs Attention',
        //     value: 'Needs Attention',
        //     category: 'Tag',
        //     color: tagColors['Needs Attention'].bg,
        //     textColor: tagColors['Needs Attention'].text
        // },
        // {
        //     label: 'Late',
        //     value: 'Late',
        //     category: 'Tag',
        //     color: tagColors['Late'].bg,
        //     textColor: tagColors['Late'].text
        // },
        // Risk Flag Filters
        {
            label: 'Carrier Non Renewal',
            value: 'Carrier Non Renewal',
            category: 'Risk Flag',
            color: riskFlagColors['Carrier Non Renewal'].bg,
            textColor: riskFlagColors['Carrier Non Renewal'].text
        },
        {
            label: 'Price Increase',
            value: 'Price Increase',
            category: 'Risk Flag',
            color: riskFlagColors['Price Increase'].bg,
            textColor: riskFlagColors['Price Increase'].text
        },
        // Billing Type as Risk Flag
        {
            label: 'Direct Billed',
            value: 'Direct',
            category: 'Risk Flag',
            color: stageColors['Policy Review'].bg,
            textColor: stageColors['Policy Review'].text
        },
        {
            label: 'Agency Billed',
            value: 'Agency',
            category: 'Risk Flag',
            color: stageColors['Quoting'].bg,
            textColor: stageColors['Quoting'].text
        },
        {
            label: 'Broker',
            value: 'Broker',
            category: 'Risk Flag',
            color: stageColors['Proposal'].bg,
            textColor: stageColors['Proposal'].text
        },
        // Expiration Date Filters
        // {
        //     label: 'Last 30 Days',
        //     value: 'Last 30 Days',
        //     category: 'Expiration Date',
        //     color: tagColors['Late'].bg,
        //     textColor: tagColors['Late'].text
        // },
        // {
        //     label: 'Next 7 Days',
        //     value: 'Next 7 Days',
        //     category: 'Expiration Date',
        //     color: tagColors['Needs Attention'].bg,
        //     textColor: tagColors['Needs Attention'].text
        // },
        // {
        //     label: 'Next 15 Days',
        //     value: 'Next 15 Days',
        //     category: 'Expiration Date',
        //     color: stageColors['Quoting'].bg,
        //     textColor: stageColors['Quoting'].text
        // },
        // {
        //     label: 'Next 30 Days',
        //     value: 'Next 30 Days',
        //     category: 'Expiration Date',
        //     color: stageColors['Policy Review'].bg,
        //     textColor: stageColors['Policy Review'].text
        // },
        // Tier Filters
        {
            label: 'Diamond',
            value: 'Diamond',
            category: 'Tier',
            color: tierColors['Diamond'].bg,
            textColor: tierColors['Diamond'].text
        },
        {
            label: 'Platinum',
            value: 'Platinum',
            category: 'Tier',
            color: tierColors['Platinum'].bg,
            textColor: tierColors['Platinum'].text
        },
        {
            label: 'Gold',
            value: 'Gold',
            category: 'Tier',
            color: tierColors['Gold'].bg,
            textColor: tierColors['Gold'].text
        },
        {
            label: 'Silver',
            value: 'Silver',
            category: 'Tier',
            color: tierColors['Silver'].bg,
            textColor: tierColors['Silver'].text
        },
        // Paymode Filters
        {
            label: 'Autopay',
            value: 'Autopay',
            category: 'Pay Mode',
            color: stageColors['Renewal Prep'].bg,
            textColor: stageColors['Renewal Prep'].text
        },
        {
            label: 'Manual',
            value: 'Manual',
            category: 'Pay Mode',
            color: stageColors['Policy Review'].bg,
            textColor: stageColors['Policy Review'].text
        }
    ];

    get groupedFilters() {
        const groups = {};
        this.filters.forEach(filter => {
            if (!groups[filter.category]) {
                groups[filter.category] = [];
            }
            const isSelected = this._selectedFilters.includes(filter.value);
            groups[filter.category].push({
                ...filter,
                style: isSelected
                    ? `background-color: ${filter.color}; color: ${filter.textColor || 'white'};`
                    : '',
                dropdownItemClass: isSelected ? 'dropdown-item selected' : 'dropdown-item'
            });
        });
        return Object.entries(groups).map(([key, value]) => {
            // Check if this category has any selected filters
            const hasSelectedFilters = value.some(filter => 
                this._selectedFilters.includes(filter.value)
            );
            return {
                key,
                value,
                isOpen: this._openDropdowns.includes(key),
                hasSelectedFilters,
                categoryButtonClass: hasSelectedFilters 
                    ? 'category-dropdown-button has-selection' 
                    : 'category-dropdown-button'
            };
        });
    }

    get hasSelectedFilters() {
        return this._selectedFilters.length > 0;
    }

    get selectedFiltersWithStyles() {
        return this.filters
            .filter(filter => this._selectedFilters.includes(filter.value))
            .map(filter => ({
                ...filter,
                label: filter.label,
                chipStyle: `background-color: ${filter.color}; color: ${filter.textColor || 'white'};`
            }));
    }

    get formattedTotalPremium() {
        const premium = this.counterData?.expiringPremium || 0;
        return premium.toLocaleString('en-US', { style: 'currency', currency: 'USD' });
    }

    get totalExpiringPolicies() {
        return this.counterData?.expiringLobs || 0;
    }

    updateFilterStyles() {
        // Force a refresh of the filter styles
        this._selectedFilters = [...this._selectedFilters];
    }

    handleFilterClick(event) {
        const selectedValue = event.currentTarget.dataset.value;
        let newFilters = [...this._selectedFilters];

        const clickedFilter = this.filters.find(filter => filter.value === selectedValue);
        const isExpirationDate = clickedFilter && clickedFilter.category === 'Expiration Date';

        if (newFilters.includes(selectedValue)) {
            // Check if this is a stage filter and if deselecting would leave no stage filters
            if (clickedFilter && clickedFilter.category === 'Stage') {
                const currentStageFilters = newFilters.filter(filter =>
                    this.filters.find(f => f.value === filter && f.category === 'Stage')
                );
                // If this is the last stage filter, prevent deselection
                if (currentStageFilters.length <= 1) {
                    // Show error message to user
                    const toastEvent = new ShowToastEvent({
                        title: 'Cannot Deselect',
                        message: 'At least one stage filter must remain selected.',
                        variant: 'warning'
                    });
                    this.dispatchEvent(toastEvent);
                    return; // Don't allow deselecting the last stage filter
                }
            }
            newFilters = newFilters.filter(filter => filter !== selectedValue);
        } else {
            if (isExpirationDate) {
                // Remove any other Expiration Date filters
                newFilters = newFilters.filter(filterValue => {
                    const filterObj = this.filters.find(f => f.value === filterValue);
                    return !(filterObj && filterObj.category === 'Expiration Date');
                });
            }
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

    // Handle category dropdown toggle
    handleCategoryClick(event) {
        const category = event.currentTarget.dataset.category;
        if (this._openDropdowns.includes(category)) {
            // Close the dropdown
            this._openDropdowns = this._openDropdowns.filter(c => c !== category);
        } else {
            // Open the dropdown (and optionally close others)
            this._openDropdowns = [...this._openDropdowns, category];
        }
    }

    // Handle filter selection from dropdown
    handleDropdownFilterClick(event) {
        const selectedValue = event.currentTarget.dataset.value;
        let newFilters = [...this._selectedFilters];

        const clickedFilter = this.filters.find(filter => filter.value === selectedValue);
        const isExpirationDate = clickedFilter && clickedFilter.category === 'Expiration Date';

        if (newFilters.includes(selectedValue)) {
            // Check if this is a stage filter and if deselecting would leave no stage filters
            if (clickedFilter && clickedFilter.category === 'Stage') {
                const currentStageFilters = newFilters.filter(filter =>
                    this.filters.find(f => f.value === filter && f.category === 'Stage')
                );
                // If this is the last stage filter, prevent deselection
                if (currentStageFilters.length <= 1) {
                    const toastEvent = new ShowToastEvent({
                        title: 'Cannot Deselect',
                        message: 'At least one stage filter must remain selected.',
                        variant: 'warning'
                    });
                    this.dispatchEvent(toastEvent);
                    return;
                }
            }
            newFilters = newFilters.filter(filter => filter !== selectedValue);
        } else {
            if (isExpirationDate) {
                // Remove any other Expiration Date filters
                newFilters = newFilters.filter(filterValue => {
                    const filterObj = this.filters.find(f => f.value === filterValue);
                    return !(filterObj && filterObj.category === 'Expiration Date');
                });
            }
            newFilters.push(selectedValue);
        }

        this._selectedFilters = newFilters;
        
        // Close the dropdown after selection
        if (clickedFilter) {
            this._openDropdowns = this._openDropdowns.filter(c => c !== clickedFilter.category);
        }
        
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