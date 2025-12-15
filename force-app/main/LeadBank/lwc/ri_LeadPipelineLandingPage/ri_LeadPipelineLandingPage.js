/**
 * @description       : Landing page for Lead Bank pipeline with pill-based filters and data table
 * @author            : Sumee
 * @group             : Lead Bank
 */
import { LightningElement, track } from 'lwc';
import getLeadBankPipelineData from '@salesforce/apex/RI_LeadBankPipelineController.getLeadBankPipelineData';
import getLeadBankPipelineCounts from '@salesforce/apex/RI_LeadBankPipelineController.getLeadBankPipelineCounts';
import checkLeadAdminAccess from '@salesforce/apex/RI_LeadBankPipelineController.checkLeadAdminAccess';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import USER_ID from '@salesforce/user/Id';
import { createCacheUtils, getCurrentUserId } from 'c/genericCacheUtils';
import saveUserFilters from '@salesforce/apex/RI_PipelineCacheController.saveUserFilters';
import loadUserFilters from '@salesforce/apex/RI_PipelineCacheController.loadUserFilters';
import clearUserFilters from '@salesforce/apex/RI_PipelineCacheController.clearUserFilters';
import getCacheStats from '@salesforce/apex/RI_PipelineCacheController.getCacheStats';

const DEFAULT_PAGE_SIZE = 25;
const DEFAULT_FILTERS = {
    limitSize: null,
    offsetSize: null,
    searchTerm: '',
    effectiveDateFromFilter: '',
    effectiveDateToFilter: '',
    addedDateFromFilter: '',
    addedDateToFilter: '',
    lobFilter: [],
    riskStateFilter: [],
    tagFilter: [],
    statusFilter: [],
    departmentFilter: [],
    ownership: null // Will be set based on user permissions
};

export default class Ri_LeadPipelineLandingPage extends NavigationMixin(LightningElement) {
    // Create cache utilities for this pipeline
    cacheUtils = createCacheUtils({
        saveUserFilters,
        loadUserFilters,
        clearUserFilters,
        getCacheStats
    }, 'LeadPipeline');

    // @track leads = [];
    @track summary = {};
    @track loading = false;
    @track error = null;
    pageSize = DEFAULT_PAGE_SIZE;
    pageNumber = 1;
    totalRecords = 0;
    @track filters = { ...DEFAULT_FILTERS };
    @track activeFilterSections = [];

    currentUserId = USER_ID;
    searchDebounceTimeout = null;

    @track sortBy;
    @track sortDirection;

    @track modals = {
        filter: false,
        addNew: false,
        assign: false,
        claim: false
    };
    hasLeadAdminAccess = false;
    rowId = null;
    actionRow = null;

    assignedCount;
    unassignedCount;
    claimedCount;

    assignedLeads;
    unassignedLeads;
    claimedLeads;

    // Getter for filter summary chips to display on landing page
    get filterSummaryChips() {
        const chips = [];
        
        // Effective Date
        if (this.filters.effectiveDateFromFilter || this.filters.effectiveDateToFilter) {
            const from = this.filters.effectiveDateFromFilter || 'Any';
            const to = this.filters.effectiveDateToFilter || 'Any';
            chips.push({
                // label: `Effective Date: ${from} - ${to}`,
                label: 'Effective Date',
                key: 'effectiveDate',
                type: 'dateRange'
            });
        }

        // Added Date
        if (this.filters.addedDateFromFilter || this.filters.addedDateToFilter) {
            const from = this.filters.addedDateFromFilter || 'Any';
            const to = this.filters.addedDateToFilter || 'Any';
            chips.push({
                // label: `Added Date: ${from} - ${to}`,
                label: 'Added Date',
                key: 'addedDate',
                type: 'dateRange'
            });
        }

        // LOB
        if (this.filters.lobFilter && this.filters.lobFilter.length > 0) {
            chips.push({
                // label: `LOB: ${this.filters.lobFilter.join(', ')}`,
                label: 'Policy Type',
                key: 'lob',
                type: 'multiSelect'
            });
        }

        // Risk State
        if (this.filters.riskStateFilter && this.filters.riskStateFilter.length > 0) {
            chips.push({
                // label: `Risk State: ${this.filters.riskStateFilter.join(', ')}`,
                label: 'Risk State',
                key: 'riskState',
                type: 'multiSelect'
            });
        }

        // Tag - show actual selected tag values
        if (this.filters.tagFilter && this.filters.tagFilter.length > 0) {
            // Create individual chips for each selected tag
            this.filters.tagFilter.forEach(tag => {
                chips.push({
                    label: tag,
                    key: `tag-${tag}`,
                    type: 'tag'
                });
            });
        }

        // Status
        if (this.filters.statusFilter && this.filters.statusFilter.length > 0) {
            chips.push({
                // label: `Status: ${this.filters.statusFilter.join(', ')}`,
                label: 'Status',
                key: 'status',
                type: 'multiSelect'
            });
        }

        // Department
        if (this.filters.departmentFilter && this.filters.departmentFilter.length > 0) {
            chips.push({
                label: 'Department',
                key: 'department',
                type: 'multiSelect'
            });
        }

        return chips;
    }

    get hasActiveFilters() {
        return this.filterSummaryChips.length > 0;
    }

    get isDataReady() {
        // For Admin: Need both counts and at least one lead array populated
        if (this.hasLeadAdminAccess) {
            return this.assignedCount !== undefined && 
                   this.unassignedCount !== undefined &&
                   (this.assignedLeads !== undefined || this.unassignedLeads !== undefined);
        } else {
            // For User: Need both counts and at least one lead array populated
            return this.assignedCount !== undefined && 
                   this.claimedCount !== undefined &&
                   (this.assignedLeads !== undefined || this.claimedLeads !== undefined);
        }
    }

    // Add this getter
    get showFullPageLoading() {
        // Show loading if: actively loading OR data not ready yet
        return this.loading || !this.isDataReady;
    }

    
    /**
     * @description Gets active filter sections based on current filters
     */
    getActiveFilterSections() {
        const sections = [];
        if (this.filters.effectiveDateFromFilter || this.filters.effectiveDateToFilter) {
            sections.push('effectiveDate');
        }
        if (this.filters.addedDateFromFilter || this.filters.addedDateToFilter) {
            sections.push('addedDate');
        }
        if (this.filters.lobFilter && this.filters.lobFilter.length > 0) {
            sections.push('lob');
        }
        if (this.filters.riskStateFilter && this.filters.riskStateFilter.length > 0) {
            sections.push('riskState');
        }
        if (this.filters.tagFilter && this.filters.tagFilter.length > 0) {
            sections.push('tag');
        }
        if (this.filters.statusFilter && this.filters.statusFilter.length > 0) {
            sections.push('status');
        }
        return sections;
    }

    connectedCallback() {
        this.loadPersistedFilters().then(() => {
            this.checkPermission().then(() => {
                this.init();
            }).catch(error => {
                console.error('Permission check error:', error);
                // Workaround: Default to non-admin access if permission check fails
                // This allows the component to load even if permission check has issues
                this.hasLeadAdminAccess = false;
                this.filters.ownership = 'assigned';
                this.init();
            });
        }).catch(error => {
            console.error('Error loading persisted filters:', error);
            // Fallback to default behavior if filter loading fails
            this.checkPermission().then(() => {
                this.init();
            }).catch(permError => {
                console.error('Permission check error:', permError);
                this.hasLeadAdminAccess = false;
                this.filters.ownership = 'assigned';
            this.init();
            });
        });
    }

    async checkPermission() {
        try {
            this.hasLeadAdminAccess = await checkLeadAdminAccess();
            console.log('hasLeadAdminAccess', this.hasLeadAdminAccess);
            // Only set ownership if it's not already set from persisted filters
            if (!this.filters.ownership) {
                this.filters.ownership = this.hasLeadAdminAccess ? 'unassigned' : 'assigned';
            }
        } catch (error) {
            // Workaround: Log error but don't throw - default to non-admin access
            console.warn('Permission check failed, defaulting to non-admin access:', error.body?.message || error.message);
            this.hasLeadAdminAccess = false;
            // Only set ownership if it's not already set from persisted filters
            if (!this.filters.ownership) {
                this.filters.ownership = 'assigned';
            }
        }
    }

    async init() {
        await this.executeWithLoading(async () => {
            await Promise.all([this.fetchTotalCount(), this.loadData('all')]);
        });
	}

    async executeWithLoading(asyncFunction) {
		this.loading = true;
		this.error = null;
		try {
			await asyncFunction();
        } catch (error) {
            this.error = this.extractErrorMessage(error);
            this.assignedLeads = [];
            this.unassignedLeads = [];
            this.claimedLeads = [];
		} finally {
			this.loading = false;
		}
	}

    extractErrorMessage(err) {
		return (err && err.body && err.body.message) ||
			(err && err.message) ||
			"An error occurred while loading data";
	}

    async fetchTotalCount() {
        try {
            const countParams = this.buildApexParams(this.filters);
            if(this.hasLeadAdminAccess) {
                const assignedCount = await getLeadBankPipelineCounts({ params: countParams, category: 'assigned', leadAdmin: true });
                this.assignedCount = assignedCount || 0;
                const unassignedCount = await getLeadBankPipelineCounts({ params: countParams, category: 'unassigned', leadAdmin: true });
                this.unassignedCount = unassignedCount || 0;
        } else {
                const assignedCount = await getLeadBankPipelineCounts({ params: countParams, category: 'assigned', leadAdmin: false });
                this.assignedCount = assignedCount || 0;
                const claimedCount = await getLeadBankPipelineCounts({ params: countParams, category: 'claimed', leadAdmin: false });
                this.claimedCount = claimedCount || 0;
            }
        } catch (err) {
            console.error('Error fetching count:', err);
            this.assignedCount = 0;
            this.unassignedCount = 0;
            this.claimedCount = 0;
        }
    }

    buildApexParams(filters = {}) {
        return {
            limitSize: filters?.limitSize || null,
            offsetSize: filters?.offsetSize || null,
            searchTerm: filters?.searchTerm || '',
            effectiveDateFromFilter: filters?.effectiveDateFromFilter || '',
            effectiveDateToFilter: filters?.effectiveDateToFilter || '',
            addedDateFromFilter: filters?.addedDateFromFilter || '',
            addedDateToFilter: filters?.addedDateToFilter || '',
            lobFilter: filters?.lobFilter || [],
            riskStateFilter: filters?.riskStateFilter || [],
            tagFilter: filters?.tagFilter || [],
            statusFilter: filters?.statusFilter || [],
            statuses: filters?.statuses || [],
            sortBy: filters?.sortBy || 'CreatedDate',
            sortDirection: filters?.sortDirection || 'DESC',
            ...filters
        }
    }

    transformPolicyData(data, currentUserId, hasAdminAccess) {
        if (!data || data.length === 0) {
            return [];
        }

        return data.map(policy => {
            const canViewSensitiveInfo = hasAdminAccess || (policy.OwnerId === currentUserId);
            const isClaimed = policy.Lead_Assigned_To__c != null && policy.OwnerId === policy.Lead_Assigned_To__c;
            return {
                // Core fields
                Id: policy.Id,
                Name: policy.Name,
                // Account fields (with permission check)
                accountName: canViewSensitiveInfo ? (policy.VRNA__Account__r?.Name || null) : null,
                accountId: canViewSensitiveInfo ? policy.VRNA__Account__c : null,
                accountUrl: canViewSensitiveInfo && policy.VRNA__Account__c 
                    ? `/lightning/r/Account/${policy.VRNA__Account__c}/view` 
                    : null,
                policyUrl: `/lightning/r/VRNA__Policy__c/${policy.Id}/view`,
                email: canViewSensitiveInfo ? (policy.VRNA__Account__r?.VRNA__Email__c || null) : null,
                phone: canViewSensitiveInfo 
                    ? (policy.VRNA__Account__r?.Phone || policy.VRNA__Account__r?.VRNA__Cell_Phone__c || null)
                    : null,
                ReferralSource: canViewSensitiveInfo ? (policy.VRNA__Account__r?.VRNA__Referral_Source__c || null) : null,
                // Policy fields (mapped to expected field names)
                policyType: policy.VRNA__Policy_Type__c || null,
                Status__c: policy.VRNA__Status__c || null,
                Effective_Date__c: policy.VRNA__Effective_Date__c || null,
                targetPremium: policy.VRNA__Target_Premium__c || null,
                riskState: policy.VRNA__Policy_Issuing_State_picklist__c || null,
                department: policy.VRNA__Department__c || null,
                // Assignment fields
                assignedTo: policy.Lead_Assigned_To__c || null,
                assignedToName: policy.Lead_Assigned_To__r?.Name || null,
                ownerName: policy.Owner?.Name || null,
                ownerId: policy.OwnerId || null,
                // Date fields
                createdDate: policy.CreatedDate || null,
                lastModifiedDate: policy.LastModifiedDate || null,
                // Computed fields
                isClaimed: isClaimed,
                claimDate: isClaimed ? policy.LastModifiedDate : null,
                assignedWindow: (policy.Lead_Bank__r && policy.Lead_Bank__r.Assign_Window__c) 
                    ? policy.Lead_Bank__r.Assign_Window__c : null,
                leadBankTag: policy.Lead_Bank_Tag__c || ''
            };
        });
    }

    async loadData(category) {
		this.loading = true;
		this.error = null;
        try {
            const params = this.buildQueryParams();
            if(this.hasLeadAdminAccess) {
                if (category === 'assigned') {
                    const assignedData = await getLeadBankPipelineData( { params: params, category: 'assigned', leadAdmin: true });
                    this.assignedLeads = this.transformPolicyData(assignedData, this.currentUserId, this.hasLeadAdminAccess);
                } else if (category === 'unassigned') {
                    const unassignedData = await getLeadBankPipelineData( { params: params, category: 'unassigned', leadAdmin: true });
                    this.unassignedLeads = this.transformPolicyData(unassignedData, this.currentUserId, this.hasLeadAdminAccess);
                } else {
                    const assignedData = await getLeadBankPipelineData( { params: params, category: 'assigned', leadAdmin: true });
                    const unassignedData = await getLeadBankPipelineData( { params: params, category: 'unassigned', leadAdmin: true });
                    this.assignedLeads = this.transformPolicyData(assignedData, this.currentUserId, this.hasLeadAdminAccess);
                    this.unassignedLeads = this.transformPolicyData(unassignedData, this.currentUserId, this.hasLeadAdminAccess);
                }
            } else {
                if (category === 'assigned') {
                    const assignedData = await getLeadBankPipelineData( { params: params, category: 'assigned', leadAdmin: false });
                    this.assignedLeads = this.transformPolicyData(assignedData, this.currentUserId, this.hasLeadAdminAccess);
                } else if (category === 'claimed') {
                    const claimedData = await getLeadBankPipelineData( { params: params, category: 'claimed', leadAdmin: false });
                    this.claimedLeads = this.transformPolicyData(claimedData, this.currentUserId, this.hasLeadAdminAccess);
                } else {
                    const assignedData = await getLeadBankPipelineData( { params: params, category: 'assigned', leadAdmin: false });
                    const claimedData = await getLeadBankPipelineData( { params: params, category: 'claimed', leadAdmin: false });
                    this.assignedLeads = this.transformPolicyData(assignedData, this.currentUserId, this.hasLeadAdminAccess);
                    this.claimedLeads = this.transformPolicyData(claimedData, this.currentUserId, this.hasLeadAdminAccess);
                }
            }
        } catch (err) {
            console.error("Error loading data:", err);
            throw err
		} finally {
            this.loading = false;
        }
	}

    async handlePageNavigate(event) {
        try {
            const { category, pageNumber } = event.detail;
            await this.executeWithLoading(async () => {
                this.pageNumber = pageNumber;
                await this.loadData(category);
            });
        } catch (err) {
            console.error("Error in handlePageNavigate:", err);
            throw err;
        }
    }

    buildQueryParams() {
		const offset = (this.pageNumber - 1) * this.pageSize;
		const params = {
			...this.filters,
			limitSize: this.pageSize,
			offsetSize: offset
		};
		return params;
	}

    async handleSearch(event) {
        const { searchTerm } = event.detail;
        this.filters.searchTerm = searchTerm;
        
        // Persist filters to cache
        await this.persistFilters();
        
        await this.resetToFirstPageAndRefresh();
    }

    handleAddNew() {
        this.modals.addNew = true;
    }

    handleCloseAddNewModal() {
        this.modals.addNew = false;
    }

    async handleLeadCreated(event) {
        this.modals.addNew = false;
        await this.init();
    }

    handleOpenFilterModal() {
        this.modals.filter = true;
    }

    handleCloseFilterModal() {
        this.modals.filter = false;
    }

    async handleFilterChange(event) {
        const filterChanges = event.detail?.filters || event.detail;

        // Create a new filters object to trigger reactivity
        this.filters = {
            ...this.filters,
            ...filterChanges
        };
        
        // Update active filter sections
        this.activeFilterSections = this.getActiveFilterSections();
        
        // Persist filters to cache
        await this.persistFilters();
        
        await this.resetToFirstPageAndRefresh();
    }

    async resetToFirstPageAndRefresh() {
        this.pageNumber = 1;
        await this.init();
    }

    handleActiveSectionsChange(event) {
        this.activeFilterSections = event.detail.activeSections;
    }

    async handleSortChange(event) {
        // Update filters with new sorting parameters
		this.filters = {
			...this.filters,
			sortBy: event.detail.sortBy,
			sortDirection: event.detail.sortDirection
		};
        
        // Persist filters to cache
        await this.persistFilters();
        
        await this.resetToFirstPageAndRefresh();
    }

    async handleResetFilters() {
        // Reset to default filters based on user role
        this.filters = { ...DEFAULT_FILTERS };
        this.activeFilterSections = [];
        
        // Clear persisted filters from cache
        await this.clearPersistedFilters();
        
        await this.resetToFirstPageAndRefresh();
    }


    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    handleActionEvent(event) {
        event.stopPropagation();
        this.rowId = event.detail.rowId;
        // this.actionRow = this.leads.find(lead => lead.Id === event.detail.rowId);
        this.actionRow = this.findLeadById(event.detail.rowId);

        switch (event.detail.eventName) {
            case 'assign':
            case 're-assign':
                this.handleOpenAssignModal(event.detail.eventName);
                break;
            case 'claim':
                this.handleOpenClaimModal();
                break;
            case 'view':
                this.handleViewLead();
                break;
            default:
                break;
        }
    }

    findLeadById(leadId) {
        // Search in all datasets
        return this.assignedLeads?.find(lead => lead.Id === leadId) ||
               this.unassignedLeads?.find(lead => lead.Id === leadId) ||
               this.claimedLeads?.find(lead => lead.Id === leadId);
    }

    handleOpenAssignModal(assignType) {
        this.modals.assign = true;
        this.assignType = assignType || 'assign';
    }

    handleCloseAssignModal() {
        this.modals.assign = false;
        this.rowId = null;
        this.actionRow = null;
    }

    async handleAssignSuccess(event) {
        this.modals.assign = false;
        this.rowId = null;
        this.actionRow = null;
        // Reload data to reflect the assignment
        await this.init();
    }

    handleOpenClaimModal() {
        this.modals.claim = true;
    }

    handleCloseClaimModal() {
        this.modals.claim = false;
        this.rowId = null;
        this.actionRow = null;
    }

    async handleClaimSuccess(event) {
        this.modals.claim = false;
        this.rowId = null;
        this.actionRow = null;
        // Switch to "claimed" view for producers
        if (!this.hasLeadAdminAccess) {
            this.filters.ownership = 'claimed';
        }
        // Reload data to reflect the claim
        await this.init();
    }

    handleViewLead() {
        if (!this.rowId) return;
        
        // Navigate to the policy record
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.rowId,
                actionName: 'view'
            }
        });
    }

    /**
     * @description Loads and merges filters from multiple sources (URL, Platform Cache, localStorage, defaults)
     * Priority: URL > Platform Cache > localStorage > defaults
     */
    async loadPersistedFilters() {
        try {
            const userId = getCurrentUserId();
            
            // Load filters from different sources using cross-browser loading
            const crossBrowserFilters = await this.cacheUtils.loadFiltersCrossBrowser(userId);
            
            // Merge filters with priority
            this.filters = this.cacheUtils.mergeFilters(this.filters, crossBrowserFilters);
            
            // Update active filter sections if we have filters
            if (this.hasActiveFilters) {
                this.activeFilterSections = this.getActiveFilterSections();
            }
            
        } catch (error) {
            console.error('Error loading persisted filters:', error);
            // Fallback to default filters
            this.filters = { ...DEFAULT_FILTERS };
        }
    }

    /**
     * @description Persists current filters to Platform Cache, localStorage
     */
    async persistFilters() {
        try {
            const userId = getCurrentUserId();
            // Use cross-browser persistence (Platform Cache + localStorage)
            await this.cacheUtils.persistFiltersCrossBrowser(this.filters, userId);
        } catch (error) {
            console.error('Error persisting filters:', error);
        }
    }

    /**
     * @description Clears all persisted filters from Platform Cache, localStorage
     */
    async clearPersistedFilters() {
        try {
            const userId = getCurrentUserId();
            
            // Use cross-browser clearing (Platform Cache + localStorage)
            await this.cacheUtils.clearFiltersCrossBrowser(userId);
        } catch (error) {
            console.error('Error clearing persisted filters:', error);
        }
    }
}
