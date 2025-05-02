import { LightningElement } from 'lwc';
import getPolicyPipelineData from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineData';
import getPolicyPipelineCount from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineCount';
import hasPermission from "@salesforce/customPermission/RNG_Beta_User_Visibility";
import imageUrl from "@salesforce/resourceUrl/RI_Stay_Tuned";

export default class PolicyPipelineLandingPage extends LightningElement {
    policies = [];
    error;
    loading = true;
    pageSize = 25;
    pageNumber = 1;
    totalRecords = 0;
    totalPages = 0;
    selectedFilter = '';
    searchTerm = '';
    stayTunedImageUrl = imageUrl
    // isModalOpen = false;  To be implemented Next Kanban

    connectedCallback() {
        this.init();
    }

    // Component visible to only Beta Users
    get hasBetaPermission(){
        return hasPermission;
    }
    /**
     * @description Initializes component by loading policy data and count
     * Handles loading state and error handling
     * Fetches total count and policy data in parallel using Promise.all for better performance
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
            this.error = err;
            this.policies = [];
        } finally {
            this.loading = false;
        }
    }

    async fetchTotalCount() {
        try {
            const count = await getPolicyPipelineCount({tagFilter: this.selectedFilter, searchTerm: this.searchTerm});
            this.totalRecords = count;
            console.log('Total Records: ', this.totalRecords);  
            this.totalPages = Math.ceil(count / this.pageSize);
        } catch(err) {
            console.error('Error fetching count:', err);
            throw err;
        }
    }

    async loadData() {
        const offset = (this.pageNumber - 1) * this.pageSize;
        try {
            const params = {
                limitSize: this.pageSize,
                offsetSize: offset,
                tagFilter: this.selectedFilter,
                searchTerm: this.searchTerm
            };
            
            console.log('Data params:', JSON.stringify(params));
            const data = await getPolicyPipelineData({params: params});
            
            console.log('Data: ', data);
            this.policies = data.map(policy => {
                return {
                    ...policy,
                    email: policy.VRNA__Account__r.VRNA__Email__c,
                    phone: policy.VRNA__Account__r.Phone,
                    accountLink: `/lightning/r/Account/${policy.VRNA__Account__r.Id}/view`,
                    accountName: policy.VRNA__Account__r.Name,
                    policyLink: `/lightning/r/VRNA__Policy__c/${policy.Id}/view`,
                    tag: policy.Tag__c
                };
            });
        } catch (err) {
            console.error('Error loading data:', err);
            throw err;
        }
    }

    async handleFilterChange(event) {
        this.selectedFilter = event.detail.filter;
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    /**
     * @description Handles search event from search bar component
     * @param {CustomEvent} event - Search event with searchTerm
     */
    async handleSearch(event) {
        this.searchTerm = event.detail.searchTerm;
        this.pageNumber = 1; // Reset to first page when search changes
        await this.init(); // Reload data with new search term
    }

    // To be implemented Next Kanban
    // handleOpenModal() {
    //     this.isModalOpen = true;
    // }

    // handleCloseModal() {
    //     this.isModalOpen = false;
    // }

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1 || this.loading;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages || this.loading;
    }

    async handlePreviousPage() {
        if (!this.isPreviousPageDisabled) {
            this.loading = true;
            this.error = null;
            try {
                this.pageNumber--;
                await this.loadData();
            } catch (err) {
                this.error = err;
                this.policies = [];
            } finally {
                this.loading = false;
            }
        }
    }

    async handleNextPage() {
        if (!this.isNextPageDisabled) {
            this.loading = true;
            this.error = null;
            try {
                this.pageNumber++;
                await this.loadData();
            } catch (err) {
                this.error = err;
                this.policies = [];
            } finally {
                this.loading = false;
            }
        }
    }
}