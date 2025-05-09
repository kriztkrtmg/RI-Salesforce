import { LightningElement, track } from 'lwc';
import getRenewalPipelineData from '@salesforce/apex/RI_RenewalPipelineExtractor.getRenewalPipelineData';
import getRenewalPipelineCount from '@salesforce/apex/RI_RenewalPipelineExtractor.getRenewalPipelineCount';
import hasPermission from "@salesforce/customPermission/RNG_Beta_User_Visibility";
import imageUrl from "@salesforce/resourceUrl/RI_Stay_Tuned";

export default class RenewalPipelineLandingPage extends LightningElement {
    policies = [];
    error;
    loading = true;
    pageSize = 25;
    pageNumber = 1;
    totalRecords = 0;
    totalPages = 0;
    stayTunedImageUrl = imageUrl;
    isModalOpen = false;
    
    @track activeFilterSections = [];
    @track filters = {
        limitSize: null,
        offsetSize: null,
        searchTerm: '',
        tagFilter: [],
        lobFilter: [],
        statusFilter: [],
        addedDateFromFilter: '',
        addedDateToFilter: '',
        expirationDateFromFilter: '',
        expirationDateToFilter: '',
        effectiveDateFromFilter: '',
        effectiveDateToFilter: '',
        initialPremiumMinimumFilter: '',
        initialPremiumMaximumFilter: ''
    };

    connectedCallback() {
        this.init();
    }

    get hasBetaPermission() {
        return hasPermission;
    }

    /**
     * @description Handles the active sections change event
     * @param {Event} event - The event object
     */
    handleActiveSectionsChange(event) {
        this.activeFilterSections = event.detail.activeSections;
    }

    /**
     * @description Initializes the component
     */
    async init() {
        this.loading = true;
        this.error = null;
        try {
            await Promise.all([
                this.fetchTotalCount(),
                this.loadData()
            ]);
        } catch (err) {
            this.error = (err && err.body && err.body.message) || (err && err.message) || 'An error occurred while loading data';
            this.policies = [];
        } finally {
            this.loading = false;
        }
    }

    async fetchTotalCount() {
        try {
            const countParams = { ...this.filters };
            const count = await getRenewalPipelineCount({ params: countParams });
            this.totalRecords = count;
            this.totalPages = Math.ceil(count / this.pageSize);
        } catch (err) {
            console.error('Error fetching count:', (err && err.body && err.body.message) || (err && err.message) || 'An error occurred while fetching count');
            throw err;
        }
    }

    async loadData() {
        const offset = (this.pageNumber - 1) * this.pageSize;
        try {
            const params = { ...this.filters, limitSize: this.pageSize, offsetSize: offset };
            const data = await getRenewalPipelineData({params: params });
            this.policies = data.map(policy => ({
                ...policy,
                email: policy.VRNA__Account__r?.VRNA__Email__c,
                phone: policy.VRNA__Account__r?.Phone,
                expirationDate: policy.VRNA__Expiration_Date__c,
                issuingCarrier: policy.VRNA__Issuing_Carrier__r.Name,
                policyLink: `/lightning/r/VRNA__Policy__c/${policy.Id}/view`,
                Superseded_By_Deep_Link__c: policy.VRNA__Superseded_By__r && !policy.VRNA__Superseded_By__r.CCV_Policy__c
                        ? policy.Superseded_By_Deep_Link__c
                        : '',
                renewalShellLink: policy.VRNA__Superseded_By__r && !policy.VRNA__Superseded_By__r.CCV_Policy__c
                        ? policy.Superseded_By_Deep_Link__c
                        : '',
                tag: policy.Renewal_Tag__c,
                supersededByStatus: policy.VRNA__Superseded_By__r && policy.VRNA__Superseded_By__r.VRNA__Status__c && !policy.VRNA__Superseded_By__r.CCV_Policy__c ? policy.VRNA__Superseded_By__r.VRNA__Status__c : '',
                supersededByPremium: policy.VRNA__Superseded_By__r && policy.VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c && !policy.VRNA__Superseded_By__r.CCV_Policy__c ? policy.VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c : ''
            }));
        } catch (err) {
            console.error('Error loading data:', (err && err.message) || (err && err.body && err.body.message) ||  err);
            throw err;
        }
    }

    async handleQuickFilterChange(event) {
        console.log('handleQuickFilterChange filters:', event.detail.filters);
        this.filters.tagFilter = event.detail.filters || [];
        this.pageNumber = 1;
        await this.init();
    }

    async handleFilterChange(event) {
        const filterChanges = event.detail;
        Object.keys(filterChanges).forEach(key => {
            this.filters[key] = filterChanges[key];
        });
        this.pageNumber = 1;
        await this.init();
    }

    async handleResetFilters() {
        this.filters = {
            limitSize: null,
            offsetSize: null,
            searchTerm: '',
            tagFilter: [],
            lobFilter: [],
            statusFilter: [],
            addedDateFromFilter: '',
            addedDateToFilter: '',
            expirationDateFromFilter: '',
            expirationDateToFilter: '',
            effectiveDateFromFilter: '',
            effectiveDateToFilter: '',
            initialPremiumMinimumFilter: '',
            initialPremiumMaximumFilter: ''
        };
        this.pageNumber = 1;
        await this.init();
    }

    async handleSearch(event) {
        this.filters.searchTerm = event.detail.searchTerm;
        this.pageNumber = 1;
        await this.init();
    }

    handleOpenModal() {
        this.isModalOpen = true;
    }

    handleCloseModal() {
        this.isModalOpen = false;
    }

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1 || this.loading;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages || this.loading;
    }

    async handlePreviousPage() {
        if (!this.isPreviousPageDisabled) {
            this.loading = true;
            try {
                this.pageNumber--;
                await this.loadData();
            } catch (err) {
                this.error = (err && err.body && err.body.message) || (err && err.message) || 'An error occurred while loading data';
                this.policies = [];
            } finally {
                this.loading = false;
            }
        }
    }

    async handleNextPage() {
        if (!this.isNextPageDisabled) {
            this.loading = true;
            try {
                this.pageNumber++;
                await this.loadData();
            } catch (err) {
                this.error = (err && err.body && err.body.message) || (err && err.message) || 'An error occurred while loading data';
                this.policies = [];
            } finally {
                this.loading = false;
            }
        }
    }
}