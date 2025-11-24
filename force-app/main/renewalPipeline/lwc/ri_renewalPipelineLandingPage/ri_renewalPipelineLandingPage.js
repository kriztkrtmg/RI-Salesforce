/**
 * @description       : Landing page for the Renewal Pipeline
 * @author            : Sumee
 * @group             :
 * @last modified on  : 10-27-2025
 * @last modified by  : Ranjan Koirala
**/
import { LightningElement, track } from "lwc";
// import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRenewalPipelineData from "@salesforce/apex/RI_RenewalPipelineExtractor.getRenewalPipelineData";
import getRenewalPipelineCount from "@salesforce/apex/RI_RenewalPipelineExtractor.getRenewalPipelineCount";
import getRenewalPipelineCounterData from '@salesforce/apex/RI_RenewalPipelineExtractor.getRenewalPipelineCounterData';
// import sendPortalLinks from '@salesforce/apex/RI_RenewalPipelineExtractor.sendPortalLinks';
import imageUrl from "@salesforce/resourceUrl/RI_Stay_Tuned";
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';
import { createCacheUtils, getCurrentUserId } from 'c/genericCacheUtils';
import saveUserFilters from '@salesforce/apex/RI_PipelineCacheController.saveUserFilters';
import loadUserFilters from '@salesforce/apex/RI_PipelineCacheController.loadUserFilters';
import clearUserFilters from '@salesforce/apex/RI_PipelineCacheController.clearUserFilters';
import getCacheStats from '@salesforce/apex/RI_PipelineCacheController.getCacheStats';

// Constants
const DEFAULT_PAGE_SIZE = 25;
const DEFAULT_FILTERS = {
	limitSize: null,
	offsetSize: null,
	searchTerm: "",
	quickFilters: {
		Stage: ["Renewal Prep", "Policy Review", "Quoting", "Proposal", "Pending", "Submission to Carrier(s)"]
	},
	sortBy: 'Policy_Follow_Up_Date__c',
	sortDirection: 'ASC'
};

export default class RI_RenewalPipelineLandingPage extends LightningElement {
	// Create cache utilities for this pipeline
	cacheUtils = createCacheUtils({
		saveUserFilters,
		loadUserFilters,
		clearUserFilters,
		getCacheStats
	}, 'RenewalPipeline');

	// Properties
	// policies = [];
	dueToday = [];
	futureDue = [];
	overDue = [];
	renewedData = [];
	error;
	loading = true;
	pageSize = DEFAULT_PAGE_SIZE;
	pageNumber = 1;
	// totalRecords = 0;
	// totalPages = 0;
	stayTunedImageUrl = imageUrl;
	isModalOpen = false;
	picklistLabelMap = {};
	riskFlagFields = [
		'Carrier_Related_Risk__c',
		'Claims_Related_Risk__c',
		'Coverage_Related_Risk__c',
		'Documents_Related_Risk__c',
		'Engagement_Related_Risk__c',
		'Payment_Related_Risk__c',
		'People_Related_Risk__c',
		'Risk_Profile_Related_Risk__c'
	];

	@track activeFilterSections = [];
	@track filters = { ...DEFAULT_FILTERS };
	@track isQuickFiltersCollapsed = false;
	// @track bulkActionResult = null;
	// @track showBulkResultModal = false;
	@track counterData = {};
	// @track selectedRows = [];
	// @track modals = { bulkAction: false };
	timeoutId;
	@track hasFiltersFromMoreFilters = false;

	// Lifecycle methods
	connectedCallback() {
		this.fetchPicklistLabels().then(async () => {
			await this.loadPersistedFilters();
			this.init();
		});
		// Add scroll event listener for auto-collapse
		window.addEventListener('scroll', this.handleScroll.bind(this));
	}

	disconnectedCallback() {
		// Clean up scroll event listener
		window.removeEventListener('scroll', this.handleScroll.bind(this));
	}

	handleScroll() {
		const scrollTop = document.documentElement.scrollTop;
		const windowHeight = window.innerHeight;
		const documentHeight = document.documentElement.scrollHeight;
		
		// Check if scrolled to bottom
		if (scrollTop + windowHeight >= documentHeight) {
			if (!this.isQuickFiltersCollapsed) {
				this.isQuickFiltersCollapsed = true;
			}
		}
	}

	// Collapsible quick filters getters and methods
	get getQuickFiltersIconName() {
		return this.isQuickFiltersCollapsed ? 'utility:chevronright' : 'utility:chevrondown';
	}

	get quickFiltersToggleLabel() {
		return 'Quick Filters';
	}

	get quickFiltersStyle() {
		return this.isQuickFiltersCollapsed ? 'flex-direction: row; width: 100%; gap: 1rem; margin-top: -1rem;' : 'flex-direction: column;';
	}

	get quickFiltersContainerStyle() {
		return `justify-content: ${this.isQuickFiltersCollapsed ? 'flex-start' : 'space-between'};`;
	}

	get moreFiltersStyle() {
		return this.hasFiltersFromMoreFilters ? 'filter-button active' : 'filter-button';
	}

	// Bulk action getters
	// get selectedPoliciesLength() {
	// 	return this.selectedRows.length;
	// }

	// get isActionButtonDisabled() {
	// 	return this.selectedRows.length === 0;
	// }

	// get totalPolicies() {
	// 	return this.policies ? this.policies.length : 0;
	// }

	handleToggleQuickFilters() {
		this.isQuickFiltersCollapsed = !this.isQuickFiltersCollapsed;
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
			this.filters = this.cacheUtils.mergeFilters(DEFAULT_FILTERS, crossBrowserFilters);
			
			// Update active filter sections if we have filters
			if (this.hasActiveFilters()) {
				this.activeFilterSections = this.getActiveFilterSections();
				this.hasFiltersFromMoreFilters = this.activeFilterSections.length > 0;
			}
			
		} catch (error) {
			console.error('Error loading persisted filters:', error);
			// Fallback to default filters
			this.filters = { ...DEFAULT_FILTERS };
		}
	}

	/**
	 * @description Checks if there are any active filters
	 * @returns {boolean} True if any filters are active
	 */
	hasActiveFilters() {
		const { quickFilters, ...otherFilters } = this.filters;
		
		// Check quick filters
		if (quickFilters && Object.keys(quickFilters).length > 0) {
			for (const [, value] of Object.entries(quickFilters)) {
				if (Array.isArray(value) && value.length > 0) {
					return true;
				}
			}
		}
		
		// Check other filters
		for (const [, value] of Object.entries(otherFilters)) {
			if (value !== null && value !== undefined && value !== '' && value !== false) {
				if (Array.isArray(value) && value.length > 0) {
					return true;
				} else if (!Array.isArray(value)) {
					return true;
				}
			}
		}
		
		return false;
	}

	/**
	 * @description Determines which filter sections should be open based on active filters
	 * @returns {Array} Array of active section names
	 */
	getActiveFilterSections() {
		const activeSections = [];
		
		if (this.filters.billingCompanyFilter?.length > 0) {
			activeSections.push('billingCompany');
		}
		if (this.filters.primaryProducerFilter?.length > 0) {
			activeSections.push('primaryProducer');
		}
		if (this.filters.accountManagerFilter?.length > 0) {
			activeSections.push('accountManager');
		}
		if (this.filters.houseFilter) {
			activeSections.push('house');
		}
		if (this.filters.expirationDateFromFilter || this.filters.expirationDateToFilter) {
			activeSections.push('expirationDate');
		}
		if (this.filters.followUpDateFromFilter || this.filters.followUpDateToFilter) {
			activeSections.push('followUpDate');
		}
		if (this.filters.lobFilter?.length > 0) {
			activeSections.push('lob');
		}
		if (this.filters.branchFilter?.length > 0) {
			activeSections.push('branch');
		}
		if (this.filters.departmentFilter?.length > 0) {
			activeSections.push('department');
		}
		if (this.filters.csrFilter?.length > 0) {
			activeSections.push('csr');
		}
		
		return activeSections;
	}

	// get isPreviousPageDisabled() {
	// 	return this.pageNumber <= 1 || this.loading;
	// }

	// get isNextPageDisabled() {
	// 	return this.pageNumber >= this.totalPages || this.loading;
	// }

	// Public methods
	/**
	 * @description Handles the active sections change event
	 * @param {Event} event - The event object
	 */
	handleActiveSectionsChange(event) {
		this.activeFilterSections = event.detail.activeSections;
	}

	/**
	 * @description Handles quick filter changes (e.g., tag filters)
	 * @param {Event} event - The event object containing filter details
	 */
	async handleQuickFilterChange(event) {

		// Create a completely new filters object to trigger reactivity
		this.filters = {
			...this.filters,
			quickFilters: { ...event.detail.filters } // Create a new object reference
		};

		const quickFiltersComponent = this.template.querySelector('c-ri-_renewal-pipeline-quick-filters');
		if (quickFiltersComponent) {
			quickFiltersComponent.selectedQuickFilter = this.filters.quickFilters;
		}

		this.pageNumber = 1;
		await this.init();

		// Debounce persistFilters()
		clearTimeout(this.timeoutId);
		this.timeoutId = setTimeout(() => {
			this.persistFilters();
		}, 5000); // debounce delay (ms)
	}

	/**
	 * @description Handles general filter changes
	 * @param {Event} event - The event object containing filter changes
	 */
	async handleFilterChange(event) {
		const filterChanges = event.detail;

		// Create a new filters object to trigger reactivity
		this.filters = {
			...this.filters,
			...filterChanges
		};

		// Check if there are any active filters from More Filters section
		this.hasFiltersFromMoreFilters = this.getActiveFilterSections().length > 0;
		
		// Persist filters
		this.persistFilters();
		
		await this.resetToFirstPageAndRefresh();
	}

	/**
	 * @description Resets all filters to their default values
	 */
	async handleResetFilters() {
		this.filters = { ...DEFAULT_FILTERS };
		this.hasFiltersFromMoreFilters = false;
		
		// Clear persisted filters
		this.clearPersistedFilters();

		// Reset table sort state
        const tableComponent = this.template.querySelector('c-ri-_renewal-pipeline-table');
        if (tableComponent) {
            tableComponent.resetSortState();
        }
		
		this.pageNumber = 1;
		await this.init();
	}

	/**
	 * @description Handles search functionality
	 * @param {Event} event - The event object containing search term
	 */
	async handleSearch(event) {
		this.filters.searchTerm = event.detail.searchTerm;
		
		// Persist filters
		this.persistFilters();
		
		await this.resetToFirstPageAndRefresh();
	}

	/**
	 * @description Opens the modal
	 */
	handleOpenModal() {
		this.isModalOpen = true;
	}

	/**
	 * @description Closes the modal
	 */
	handleCloseModal() {
		this.isModalOpen = false;
	}

	/**
	 * @description Handles refresh data event from the table component
	 */
	async handleRefreshData() {
		await this.executeWithLoading(async () => {
			await this.resetToFirstPageAndRefresh();
		});
	}

	/**
	 * @description Navigates to the previous page
	 */
	// async handlePreviousPage() {
	// 	if (this.isPreviousPageDisabled) return;

	// 	await this.navigateToPage(this.pageNumber - 1, 'all');
	// }

	/**
	 * @description Navigates to the next page
	 */
	// async handleNextPage() {
	// 	if (this.isNextPageDisabled) return;

	// 	await this.navigateToPage(this.pageNumber + 1, 'all');
	// }

	// Private methods
	/**
	 * @description Initializes the component by fetching data
	 */
	async init() {
		await this.executeWithLoading(async () => {
			await Promise.all([this.fetchTotalCount(), this.loadData('all'), this.loadCounterData()]);
		});
	}

	/**
	 * @description Fetches the total count of records
	 */
	async fetchTotalCount() {
		try {
			const countParams = this.buildApexParams(this.filters);
			const dueTodayCount = await getRenewalPipelineCount({ params: countParams , category: 'dueToday'});
			const futureDueCount = await getRenewalPipelineCount({ params: countParams , category: 'futureDue'});
			const overDueCount = await getRenewalPipelineCount({ params: countParams , category: 'overDue'});
			const renewedCount = await getRenewalPipelineCount({ params: countParams , category: 'renewed'});
			this.totalDueTodayCount = dueTodayCount;
			this.totalFutureDueCount = futureDueCount;
			this.totalOverDueCount = overDueCount;
			this.totalRenewedCount = renewedCount;
			// const allCount = await getRenewalPipelineCount({ params: countParams , category: 'all'});
			// this.totalRecords = allCount;
			// this.totalPages = Math.ceil(this.totalRecords / this.pageSize);
		} catch (err) {
			const errorMessage = this.extractErrorMessage(err);
			console.error("Error fetching count:", errorMessage);
			throw err;
		}
	}

	/**
	 * @description Constructs properly formatted parameters for Apex calls
	 * @param {Object} filters - The filters object
	 * @param {Object} additionalParams - Additional parameters to include
	 * @returns {Object} Properly formatted parameters object
	 */
	buildApexParams(filters = {}, additionalParams = {}) {
		return {
			limitSize: filters?.limitSize || null,
			offsetSize: filters?.offsetSize || null,
			searchTerm: filters?.searchTerm || '',
			quickFilters: filters?.quickFilters || {},
			billingCompanyFilter: filters?.billingCompanyFilter || [],
			primaryProducerFilter: filters?.primaryProducerFilter || [],
			accountManagerFilter: filters?.accountManagerFilter || [],
			houseFilter: filters?.houseFilter || false,
			expirationDateFromFilter: filters?.expirationDateFromFilter || '',
			expirationDateToFilter: filters?.expirationDateToFilter || '',
			followUpDateFromFilter: filters?.followUpDateFromFilter || '',
			followUpDateToFilter: filters?.followUpDateToFilter || '',
			lobFilter: filters?.lobFilter || [],
			branchFilter: filters?.branchFilter || [],
			departmentFilter: filters?.departmentFilter || [],
			csrFilter: filters?.csrFilter || [],
			// Add sorting parameters
			sortBy: filters?.sortBy || 'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c',
			sortDirection: filters?.sortDirection || 'ASC',
			...additionalParams
		};
	}

	/**
	 * @description Loads the policy data with current filters and pagination
	 */
	async loadData(category) {
		try {
			const params = this.buildQueryParams();
			if (category === 'dueToday') {
				const dueTodayData = await getRenewalPipelineData({ params: params, category: 'dueToday' });
				this.dueToday = this.transformPolicyData(dueTodayData);
			} else if (category === 'futureDue') {
				const futureDueData = await getRenewalPipelineData({ params: params, category: 'futureDue' });
				this.futureDue = this.transformPolicyData(futureDueData);
			} else if (category === 'overDue') {
				const overDueData = await getRenewalPipelineData({ params: params, category: 'overDue' });
				this.overDue = this.transformPolicyData(overDueData);
			} else if (category === 'renewed') {
				const renewedData = await getRenewalPipelineData({ params: params, category: 'renewed' });
				this.renewedData = this.transformPolicyData(renewedData);
			} else {
				const dueTodayData = await getRenewalPipelineData({ params: params, category: 'dueToday' });
				const futureDueData = await getRenewalPipelineData({ params: params, category: 'futureDue' });
				const overDueData = await getRenewalPipelineData({ params: params, category: 'overDue' });
				const renewedData = await getRenewalPipelineData({ params: params, category: 'renewed' });
				this.dueToday = this.transformPolicyData(dueTodayData);
				this.futureDue = this.transformPolicyData(futureDueData);
				this.overDue = this.transformPolicyData(overDueData);
				this.renewedData = this.transformPolicyData(renewedData);
				// const allData = await getRenewalPipelineData({ params: params, category: 'all' });
				// this.policies = this.transformPolicyData(allData);
			}
		} catch (err) {
			console.error("Error loading data:", err);
			throw err;
		}
	}

	/**
	 * @description Loads the counter data for quick filters summary
	 */
	async loadCounterData() {
		try {
			const params = this.buildApexParams(this.filters);
			const data = await getRenewalPipelineCounterData({ params });
			this.counterData = data;
		} catch (err) {
			console.error("Error loading counter data:", err);
			this.counterData = this.getDefaultCounterData();
		}
	}

	getDefaultCounterData() {
		return {
			savedPercentage: 0,
			expiringLobs: 0,
			expiringPremium: 0,
			// needsAttention: 0,
			// late: 0,
			renewed: 0,
			lost: 0
		};
	}

	/**
	 * @description Builds query parameters for API calls
	 * @returns {Object} The query parameters object
	 */
	buildQueryParams() {
		const offset = (this.pageNumber - 1) * this.pageSize;
		const params = {
			...this.filters,
			limitSize: this.pageSize,
			offsetSize: offset
		};
		return params;
	}

	/**
	 * @description Fetches picklist labels for risk flag fields
	 */
	async fetchPicklistLabels() {
		try {
			this.picklistLabelMap = await getPicklistLabels({
				sObjectName: 'VRNA__Policy__c',
				fieldApiNames: this.riskFlagFields
			});
		} catch (e) {
			this.picklistLabelMap = {};
		}
	}

	/**
	 * @description Transforms raw policy data into component-friendly format
	 * @param {Array} data - Raw policy data from Apex
	 * @returns {Array} Transformed policy data
	 */
	transformPolicyData(data) {
		return data.map(policy => {
			const expiringPremium = policy?.VRNA__Prior_Expired_Policy__r?.VRNA__Current_Annual_Premium__c || 0;
			const renewalPremium = policy?.VRNA__Initial_Premium_Amount__c || 0;

			// Calculate percentage increase using formula: (RP-EP)/EP * 100
			let premiumIncrease = 0;
			if (expiringPremium > 0) {
				premiumIncrease = ((renewalPremium - expiringPremium) / expiringPremium);
			}

			// Collect all risk flag fields from prior expired policy or current policy and map API values to labels
			const prior = policy?.VRNA__Status__c === 'Non-Renewed' 
				? policy 
				: (policy?.VRNA__Prior_Expired_Policy__r || {});
			let allFlags = [];
			this.riskFlagFields.forEach(field => {
				if (prior[field]) {
					allFlags = allFlags.concat(
						prior[field]
							.split(';')
							.map(f => this.picklistLabelMap[field]?.[f.trim()] || f.trim())
							.filter(Boolean)
					);
				}
			});
			const priorRiskFlags = allFlags.join(', ');

			// Tag value and color
			const tagValue = policy.Renewal_Stage__c || '';
			const email = policy?.VRNA__Account__r?.VRNA__Email__c || "";
			const phone = policy?.VRNA__Account__r?.Phone || "";

			// Only show 'Person Account - Personal Auto' (no expiration date)
			const name = `${policy?.VRNA__Account__r?.Name || ''} - ${policy?.VRNA__Policy_Type__c || ''}`;

			// Carrier display logic
			const billingCompanyName = policy?.VRNA__Billing_Company__r?.Name || '';
			const policyNumber = policy?.VRNA__Policy_Number__c || '';
			const carrierPortalUrl = policy?.VRNA__Billing_Company__r?.Carrier_Portal_URL__c || '';
			let carrierDisplay = billingCompanyName && policyNumber ? `${billingCompanyName} - ${policyNumber}` : '';

			return {
				...policy,
				email,
				phone,
				name,
				accountLink: policy?.VRNA__Account__c ? `/lightning/r/Account/${policy.VRNA__Account__c}/view` : '',
				accountName: policy?.VRNA__Account__r?.Name || '',
				policyLink: policy?.Id ? `/lightning/r/VRNA__Policy__c/${policy.Id}/view` : "",
				priorExpiredPolicyExpirationDate: policy?.VRNA__Status__c === 'Non-Renewed' 
					? this.formatDate(policy?.VRNA__Expiration_Date__c)
					: this.formatDate(policy?.VRNA__Prior_Expired_Policy__r?.VRNA__Expiration_Date__c),
				
				followUpDate: (policy?.VRNA__Status__c === 'Non-Renewed' && policy?.VRNA__Superseded_By__c)
					? (policy?.VRNA__Superseded_By__r?.Policy_Follow_Up_Date__c
						? this.formatDate(policy?.VRNA__Superseded_By__r?.Policy_Follow_Up_Date__c) : "")
					: (policy?.Policy_Follow_Up_Date__c ? this.formatDate(policy?.Policy_Follow_Up_Date__c) : ""),
					
				followUpReason: (policy?.VRNA__Status__c === 'Non-Renewed' && policy?.VRNA__Superseded_By__c)
					? (policy?.VRNA__Superseded_By__r?.Policy_Follow_Up_Reason__c || "")
					: (policy?.Policy_Follow_Up_Reason__c || ""),
				
				priorExpiredPolicyPremium: policy?.VRNA__Prior_Expired_Policy__r?.VRNA__Initial_Premium_Amount__c,
				premiumIncrease: premiumIncrease.toFixed(2),
				priorRiskFlags,
				riskCategory: policy?.VRNA__Prior_Expired_Policy__r?.Risk_Category__c || "",
				tagValue,
				primaryProducer: policy?.VRNA__Status__c === 'Non-Renewed' 
					? (policy?.VRNA__Primary_Producer__r?.Name || "")
					: (policy?.VRNA__Prior_Expired_Policy__r?.VRNA__Primary_Producer__r?.Name || ""),
				accountManager: policy?.VRNA__Status__c === 'Non-Renewed' 
					? (policy?.VRNA__Account_Manager__r?.Name || "")
					: (policy?.VRNA__Prior_Expired_Policy__r?.VRNA__Account_Manager__r?.Name || ""),
				policySummary: policy?.VRNA__Prior_Expired_Policy__r?.Policy_Summary__c || "",
				comparisonSummary: policy?.Comparison_Summary__c || "",
				renewalSummaryReceived: policy?.Renewal_Summary_Received__c || false,
				carrierDisplay,
				carrierPortalUrl,
				policyNumber,
				payMode: policy?.Pay_Mode__c || ""
			};
		});
	}

	/**
	 * @description Formats a date string for display
	 * @param {string} dateString - The date string to format
	 * @returns {string} Formatted date or empty string
	 */
	formatDate(dateString) {
		if (!dateString) return "";

		return new Date(dateString + 'T00:00:00').toLocaleDateString('en-US', {
			year: 'numeric',
			month: 'short',
			day: '2-digit'
		});
	}

	/**
	 * @description Resets to first page and refreshes data
	 */
	async resetToFirstPageAndRefresh() {
		this.pageNumber = 1;
		await this.init();
	}

	/**
	 * @description Navigates to a specific page
	 * @param {number} pageNumber - The page number to navigate to
	 */
	// async navigateToPage(pageNumber, category) {
	// 	await this.executeWithLoading(async () => {
	// 		this.pageNumber = pageNumber;
	// 		await this.loadData(category);
	// 	});
	// }

	/**
	 * @description Handles page navigation event from the renewal pipeline accordion component
	 * @param {Event} event - The event object containing page navigation details
	 */
	async handlePageNavigate(event) {
		try {
			const { category, pageNumber } = event.detail;
			await this.executeWithLoading(async () => {
				this.pageNumber = pageNumber;
				await this.loadData(category);
			});
		} catch (error) {
			console.error('Error in handlePageNavigate:', error);
			throw error;
		}
	}

	/**
	 * @description Executes a function with loading state management
	 * @param {Function} asyncFunction - The async function to execute
	 */
	async executeWithLoading(asyncFunction) {
		this.loading = true;
		this.error = null;

		try {
			await asyncFunction();
		} catch (err) {
			this.error = this.extractErrorMessage(err);
			// this.policies = [];
			this.dueToday = [];
			this.futureDue = [];
			this.overDue = [];
			this.renewedData = [];
		} finally {
			this.loading = false;
		}
	}

	/**
	 * @description Handles sorting changes from the sorting component
	 * @param {Event} event - The event object containing sort details
	 */
	async handleSortChange(event) {
		// Update filters with new sorting parameters
		this.filters = {
			...this.filters,
			sortBy: event.detail.sortBy,
			sortDirection: event.detail.sortDirection,
			sortFields: event.detail.sortFields
		};
		
		// Reset to first page when sorting changes
		this.pageNumber = 1;
		await this.init();
	}

	/**
	 * @description Extracts error message from error object
	 * @param {Error} err - The error object
	 * @returns {string} The extracted error message
	 */
	extractErrorMessage(err) {
		return (err && err.body && err.body.message) ||
			(err && err.message) ||
			"An error occurred while loading data";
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

	// Bulk action event handlers
	// handleRowSelection(event) {
	// 	try {
	// 		if (event.detail && event.detail.dispatchedRows) {
	// 			this.selectedRows = event.detail.dispatchedRows.map(row => row.Id);
	// 		} else {
	// 			console.error('Invalid row selection event structure in landing page:', event.detail);
	// 		}
	// 	} catch (error) {
	// 		console.error('Error in handleRowSelection:', error);
	// 	}
	// }

	// handleOpenBulkActionModal() {
	// 	this.modals.bulkAction = true;
	// }

	// handleCloseBulkActionModal() {
	// 	this.modals.bulkAction = false;
	// }

	// handleSendPortalLink() {
	// 	this.handleCloseBulkActionModal();
	// 	this.sendPortalLinks();
	// }

	// async sendPortalLinks() {
	// 	try {
	// 		this.loading = true;
	// 		const policyIds = this.selectedRows; // selectedRows already contains policy IDs
	// 		if (policyIds.length === 0) {
	// 			this.showToast('Warning', 'Please select at least one policy to send portal links.', 'warning');
	// 			return;
	// 		}
	// 		const result = await sendPortalLinks({ policyIds: policyIds });
	// 		this.bulkActionResult = result;
	// 		this.showBulkResultModal = true;
	// 		this.selectedRows = [];
	// 		this.clearTableSelection();
	// 	} catch (error) {
	// 		this.showToast(
	// 			'Error',
	// 			'Error sending portal links: ' + (error?.body?.message || error?.message || 'Unknown error'),
	// 			'error'
	// 		);
	// 		console.error('Error sending portal links:', error);
	// 	} finally {
	// 		this.loading = false;
	// 	}
	// }

	// clearTableSelection() {
	// 	try {
	// 		const tableComponent = this.template.querySelector('c-ri-_renewal-pipeline-table');
	// 		if (tableComponent && typeof tableComponent.clearSelection === 'function') {
	// 			tableComponent.clearSelection();
	// 		}
	// 	} catch (error) {
	// 		console.error('Error clearing table selection:', error);
	// 	}
	// }

	// showToast(title, message, variant) {
	// 	this.dispatchEvent(
	// 		new ShowToastEvent({
	// 			title,
	// 			message,
	// 			variant
	// 		})
	// 	);
	// }

	// handleBulkResultModalClose() {
	// 	this.showBulkResultModal = false;
	// 	this.bulkActionResult = null;
	// }
}
