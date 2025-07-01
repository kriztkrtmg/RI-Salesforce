/**
 * @description       : Landing page for partner bank
 * @author            : Sushant Babu Luitel
 * @group             : Partner Bank
 * @last modified on  : 01-07-2025
 * @last modified by  : Sushant Babu Luitel
 */
import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getPartnerBank from '@salesforce/apex/RI_PartnerBankQueryService.getPartnerBank';
import getPartnerBankCount from '@salesforce/apex/RI_PartnerBankQueryService.getPartnerBankCount';
import USER_ID from '@salesforce/user/Id';
import getPartnerClaimableLimit from '@salesforce/apex/RI_UserAccountQuery.getPartnerClaimableLimit';
import getClaimedPartnersCount from '@salesforce/apex/RI_PartnerBankQueryService.getClaimedPartnersCount';
import claimPartners from '@salesforce/apex/RI_PartnerBankQueryService.claimPartners';

export default class Ri_PartnerBankLandingPage extends LightningElement {
    @track heading = 'Partner Bank';
    @track partners = [];
    @track isAdmin = false;
    error;
    loading = true;
    pageSize = 25;
    pageNumber = 1;
    isAppending = false;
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
        addNew: false,
        claimConfirmation: false,
    };
    @track activeFilterSections = [];
    @track selectedRows = [];
    @track partnerClaimableLimit = 0;
    @track partnerClaimed = 0;

    get totalPartners() {
        return this.partners.length;
    }

    get selectedRowsCount() {
        return this.selectedRows.length;
    }

    get remainingClaimableLimit() {
        const remainingLimit = this.partnerClaimableLimit;
        return remainingLimit >= 0 ? remainingLimit : 0;
    }

    get canClaimSelected() {
        return this.selectedRows.length <= this.remainingClaimableLimit;
    }

    get claimConfirmationMessage() {
        if (this.selectedRows.length === 1) {
            return `You are about to claim 1 partner.`;
        }
        return `You are about to claim ${this.selectedRows.length} partners.`;
    }

    get selectedPartnerNames() {
        return this.selectedRows.map(row => 
            row.Name || row.name || row.Partner_Name__c || 'Unknown Partner'
        ).slice(0, 5);
    }

    get hasMoreSelectedPartners() {
        return this.selectedRows.length > 5;
    }

    get additionalPartnersCount() {
        return this.selectedRows.length - 5;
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
            await Promise.all([this.loadData(),  this.calculatePartnerClaimableLimit()]);
        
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
            
            // Load data and total count in parallel for first page
            if (this.pageNumber === 1) {
                const [data, totalCount] = await Promise.all([
                    getPartnerBank({ params: params }),
                    this.fetchTotalCount()
                ]);
                console.log('totalCount', totalCount);
                
                // Format addresses for each partner
                this.partners = data.map(partner => ({
                    ...partner,
                    formattedAddress: this._formatAddress(partner)
                }));
            } else {
                const data = await getPartnerBank({ params: params }); // For subsequent pages, only load data
                this.partners = [...this.partners, ...data.map(partner => ({
                    ...partner, 
                    formattedAddress: this._formatAddress(partner)
                }))];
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
            return count;
        } catch (error) {
            console.error('Error fetching total count:', error);
            throw error;
        }
    }

    async checkIsAdmin() {
        const user = await getUser({ userId: USER_ID });
        this.isAdmin = user.Profile.Name === 'System Administrator';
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
        const filterChanges = event.detail;  // Update filters object with new filter values from event

        Object.keys(filterChanges).forEach((key) => {
            this.filters[key] = filterChanges[key];
        });
        this.pageNumber = 1; // Reset to first page when filter changes
        await this.init(); // Reload data with new filter
    }

    async handleResetFilters() {
        this.filters = {
            limitSize: this.pageSize,
            offsetSize: 1,
            searchTerm: '',
            partnerTypeFilter: [],
            leadPotentialFilter: [],
            stateFilter: '',
            cityFilter: '',
            zipCodeFilter: ''
        };
        this.pageNumber = 1;
        await this.init();
    }

    handleActiveSectionsChange(event) {
        this.activeFilterSections = event.detail.activeSections;
    }

    /**
     * @description Handle row selection from the table
     */
    handleRowSelection(event) {
        this.selectedRows = event.detail.dispatchedRows || [];
        
        // Show warning if selection exceeds remaining claimable limit
        if (this.selectedRows.length > this.remainingClaimableLimit) {
            this.showToast('Selection Warning', 
                `You have selected ${this.selectedRows.length} partners, but you can only claim ${this.remainingClaimableLimit} more partners. Please reduce your selection.`, 
                'warning');
        }
    }

    /**
     * @description Handle Add New button click
     */
    handleAddNew() {
        this.modals.addNew = true;
    }

    /**
     * @description Handle close Add New modal
     */
    handleCloseAddNewModal() {
        this.modals.addNew = false;
    }

    /**
     * @description Handle successful partner creation
     */
    async handlePartnerCreated(event) {
        event.detail.partnerId;
        this.modals.addNew = false;  // Close the modal
        this.pageNumber = 1;  // Refresh the partner list to include the new partner
        await this.init();
    }

    /**
     * @description Handle Claim button click
     */
    handleClaim() {
        if (this.selectedRows.length === 0) {
            this.showToast('No Selection', 'Please select partners to claim', 'warning');
            return;
        }
        
        // Check if selection exceeds remaining claimable limit
        if (this.selectedRows.length > this.remainingClaimableLimit) {
            this.showToast('Limit Exceeded', 
                `You can only claim ${this.remainingClaimableLimit} more partners (${this.partnerClaimed} already claimed out of ${this.partnerClaimableLimit} total limit). You have selected ${this.selectedRows.length} partners.`, 
                'error');
            return;
        }
        this.modals.claimConfirmation = true;  // Open claim confirmation modal
    }

    /**
     * @description Handle claim confirmation
     */
    async handleConfirmClaim() {
        try {
            this.loading = true;
            await claimPartners({ partnerIds: this.selectedRows.map(row => row.Id || row.id) , userId: USER_ID });

            await this.delay(2000);  // Simulate claim process
            const claimedCount = this.selectedRows.length; // Store count before clearing selections      
            this.partnerClaimed += claimedCount; // Update partner claimed count
            this.selectedRows = [];
            this.modals.claimConfirmation = false; // Close modal
            
            this.showToast('Success', 
                `Successfully claimed ${claimedCount} partners!`, 
                'success');
            
            await this.init(); // Reload data
            
        } catch (error) {
            this.showToast('Error', 'Failed to claim partners. Please try again.', 'error');
        } finally {
            this.loading = false;
        }
    }

    /**
     * @description Handle claim cancellation
     */
    handleCancelClaim() {
        this.modals.claimConfirmation = false;
    }

    /**
     * @description Format partner address, handling empty values and commas
     * @param {Object} partner - Partner object containing address fields
     * @returns {String} Formatted address string
     */
    _formatAddress(partner) {
        if (!partner) {
            return '';
        }

        const addressParts = [
            partner.Partner_Full_Address__City__s,
            partner.Partner_Full_Address__StateCode__s,
            partner.Partner_Full_Address__CountryCode__s
        ];

        // Filter out empty, null, undefined values and trim whitespace
        const validParts = addressParts
            .filter(part => part && typeof part === 'string' && part.trim() !== '')
            .map(part => part.trim());

        // Join with commas and space
        return validParts.join(', ');
    }

    /**
     * @description Validate partner bank record
     * @param {Object} record - Partner bank record to validate
     * @returns {Object} Validation result with isValid flag and errors array
     */
    validatePartnerBankRecord(record) {
        const errors = [];
        
        // Required field validations
        if (!record.name) {
            errors.push('Partner name is required');
        }
        
        if (!record.city) {
            errors.push('City is required');
        }
        
        if (!record.state) {
            errors.push('State is required');
        }
        
        // Email validation
        if (record.email && !this.isValidEmail(record.email)) {
            errors.push('Invalid email format');
        }
        
        // Phone validation (basic)
        if (record.phone && record.phone.length < 10) {
            errors.push('Phone number must be at least 10 digits');
        }
        
        return {
            isValid: errors.length === 0,
            errors: errors
        };
    }

    /**
     * @description Validate email format
     * @param {String} email - Email to validate
     * @returns {Boolean} True if valid email format
     */
    isValidEmail(email) {
        const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailRegex.test(email);
    }

    /**
     * @description Helper method to show toast messages
     */
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }

    /**
     * @description Helper method to create a delay
     */
    delay(ms) {
        return new Promise(resolve => setTimeout(resolve, ms));
    }

    async calculatePartnerClaimableLimit() {
        try {
            const [claimedCount, totalLimit] = await Promise.all([
                getClaimedPartnersCount({ userId: USER_ID }),
                getPartnerClaimableLimit({ userId: USER_ID })
            ]);
            
            this.partnerClaimed = claimedCount || 0;
            
            if (totalLimit !== null && totalLimit !== undefined) {
                this.partnerClaimableLimit = totalLimit;
            } else {
                this.partnerClaimableLimit = 0;
                console.warn('No partner claimable limit found in user account.');
            }
            
        } catch (error) {
            console.error('Error calculating partner claimable limit:', error);
            this.partnerClaimableLimit = 0;
            this.partnerClaimed = 0;
            throw error;
        }
    }
}