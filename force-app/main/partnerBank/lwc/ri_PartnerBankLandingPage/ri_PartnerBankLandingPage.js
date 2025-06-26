/**
 * @description       : Landing page for partner bank
 * @author            : Sushant Babu Luitel
 * @group             : Partner Bank
 * @last modified on  : 01-07-2025
 * @last modified by  : Sushant Babu Luitel
 */
import { LightningElement, track } from 'lwc';
import getPartnerBank from '@salesforce/apex/RI_PartnerBankQueryService.getPartnerBank';
import getPartnerBankCount from '@salesforce/apex/RI_PartnerBankQueryService.getPartnerBankCount';

export default class Ri_PartnerBankLandingPage extends LightningElement {
    @track heading = 'Partner Bank';
    @track partners = [];
    error;
    loading = true;
    pageSize = 25;
    pageNumber = 1;
    isAppending = false;
    isLoadMoreDisabled = false;
    totalCount = 0;
    @track filters = {
        limitSize: null,
        offsetSize: null,
        searchTerm: '',
        partnerTypeFilter: [],
        leadPotentialFilter: [],
        stateFilter: '',
        cityFilter: '',
        zipCodeFilter: ''
    };
    @track modals = {
        filter: false,
    };
    @track activeFilterSections = [];

    get totalPartners() {
        return this.partners.length;
    }
    get loadMoreLabel() {
        return this.isAppending ? 'Loading...' : 'Load More';
    }
    get isLoadMoreDisabled() {
        return this.totalPartners >= this.totalCount || this.isAppending;
    }
    connectedCallback() {
        this.init();
    }

    /**
     * @description Initialize the component
     */
    async init() {
        this.loading = true;
        this.error = null;
        try {
            await Promise.all([this.loadData()]);
        } catch (err) {
            this.error = err;
            this.partners = [];
        } finally {
            this.loading = false;
        }
    }

    /**
     * @description Load data
     */
    async loadData() {
        const offset = (this.pageNumber - 1) * this.pageSize;
        try {
            const params = {
                limitSize: this.pageSize,
                offsetSize: offset,
                searchTerm: this.filters.searchTerm,
                partnerTypeFilter: this.filters.partnerTypeFilter,
                leadPotentialFilter: this.filters.leadPotentialFilter,
                stateFilter: this.filters.stateFilter,
                cityFilter: this.filters.cityFilter,
                zipCodeFilter: this.filters.zipCodeFilter,
            };
            const data = await getPartnerBank({ params: params });
            console.log('the data fetched is', data);
            if (this.pageNumber === 1) {
                this.partners = data;
            } else {
                this.partners = [...this.partners, ...data];
            }
        } catch (error) {
            console.error('Error loading data:', error);
            throw error;
        }
    }

    async fetchTotalCount() {
        try {
            const countParams = {
                searchTerm: this.filters.searchTerm,
                partnerTypeFilter: this.filters.partnerTypeFilter,
                leadPotentialFilter: this.filters.leadPotentialFilter,
                stateFilter: this.filters.stateFilter,
                cityFilter: this.filters.cityFilter,
                zipCodeFilter: this.filters.zipCodeFilter,
            };
            const count = await getPartnerBankCount({ params: countParams });
            this.totalCount = count;
        } catch (error) {
            console.error('Error fetching total count:', error);
            throw error;
        }

    }

    async handleSearch(event) {
        this.filters.searchTerm = event.detail.searchTerm;
        this.pageNumber = 1;
        await this.init();
    }

    handleOpenFilterModal() {
        this.modals.filter = true;
    }

    handleCloseFilterModal() {
        this.modals.filter = false;
    }

    async handleLoadMore() {
        if (!this.isLoadMoreDisabled && !this.isAppending) {
            this.isAppending = true;
            this.error = null;
            try {
                this.pageNumber++;
                await this.loadData();
            } catch (err) {
                this.error = err;
            } finally {
                this.isAppending = false;
            }
        }
    }

    async handleFilterChange(event) {
        // Update filters object with new filter values from event
        const filterChanges = event.detail;
        Object.keys(filterChanges).forEach((key) => {
            this.filters[key] = filterChanges[key];
        });
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    async handleResetFilters() {
        this.filters = {
            limitSize: null,
            offsetSize: null,
            searchTerm: '',
            partnerTypeFilter: [],
            leadPotentialFilter: [],
            stateFilter: [],
            cityFilter: '',
            zipCodeFilter: null
        };
        this.pageNumber = 1;
        await this.init();
    }

    handleActiveSectionsChange(event) {
        this.activeFilterSections = event.detail.activeSections;
    }

}