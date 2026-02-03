/**
 * @description Custom Renewal Table Component
 * @author Renegade
 * @group Renewal Pipeline
 */
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import checkPolicyAndRedirect from '@salesforce/apex/RI_Policy_Check_Duplicate_Renewal.checkPolicyAndRedirect';
import getSupersededPolicyId from '@salesforce/apex/RI_Policy_Check_Duplicate_Renewal.getSupersededPolicyId';

export default class Ri_customRenewalTable extends NavigationMixin(LightningElement) {
    @api policies = [];
    @api loading = false;
    @api totalCount = 0;
    @api pageSize = 25;
    @api pageNumber = 1;

    @track selectedRows = new Set();
    @track selectAll = false;
    @track drawerPolicyId = '';
    @track drawerHasNoAccess = false;
    @track drawerErrorType = ''; // '403', '404', '500' or empty

    // Sorting state
    @track sortedBy = '';
    @track sortDirection = 'ASC';

    // Field mapping from UI column names to database field names
    // Note: Display values come from the superseding policy for renewal-specific data
    fieldMapping = {
        'policyType': 'VRNA__Policy_Type__c',
        'accountName': 'VRNA__Account__r.Name',
        'policyNumber': 'VRNA__Policy_Number__c',
        'carrierName': 'VRNA__Billing_Company__r.Name',
        'stage': 'VRNA__Superseded_By__r.VRNA__Status__c',
        'expirationDate': 'VRNA__Expiration_Date__c',
        'renewalPremium': 'VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c',
        'followUpDate': 'VRNA__Superseded_By__r.Policy_Follow_Up_Date__c',
        'followUpReason': 'VRNA__Superseded_By__r.Policy_Follow_Up_Reason__c',
        'producer': 'VRNA__Primary_Producer__r.Name',
        'accountManager': 'VRNA__Account_Manager__r.Name',
        'payMode': 'Pay_Mode__c'
    };

    // Sortable columns configuration
    sortableColumns = new Set([
        'policyType',
        'policyNumber',
        'stage',
        'renewalPremium',
        'followUpDate',
        'producer',
        'payMode'
    ]);

    get hasPolicies() {
        return this.policies && this.policies.length > 0;
    }

    get formattedPolicies() {
        if (!this.policies || this.policies.length === 0) {
            return [];
        }
        
        return this.policies.map(policy => {
            // Use superseding status first, then fall back to current policy status
            // Priority: Superseding Renewal_Stage__c > Superseding Status > Current Renewal_Stage__c > Current Status
            // Normalize status values to match CSS selectors
            let status = policy.policyStatus || '';
            
            // Normalize status values to match CSS data-status selectors
            if (status === 'Submission to Carrier(s)') {
                status = 'Submission To Carrier';
            }
            
            // Ensure status is always set - default to "No Renewal Shell" if empty
            // This ensures the CSS data-status selector always matches
            if (!status || status.trim() === '') {
                status = 'No Renewal Shell';
            }
            
            // Build links for policy, account, producer, and account manager
            const policyLink = policy.Id ? `/lightning/r/VRNA__Policy__c/${policy.Id}/view` : '';
            const accountLink = policy.VRNA__Account__c ? `/lightning/r/Account/${policy.VRNA__Account__c}/view` : '';
            const producerLink = policy.VRNA__Primary_Producer__c ? `/lightning/r/User/${policy.VRNA__Primary_Producer__c}/view` : '';
            const accountManagerLink = policy.VRNA__Account_Manager__c ? `/lightning/r/User/${policy.VRNA__Account_Manager__c}/view` : '';
            
            // Helper function to return empty string if value is empty (no "-")
            const getDisplayValue = (value) => {
                return (value && value.trim() !== '') ? value : '';
            };
            
            // Check if there's a superseded policy AND it's not a CCV policy
            // A policy has a valid superseded policy if:
            // 1. VRNA__Superseded_By__c exists (the lookup ID)
            // 2. VRNA__Superseded_By__r exists (user has access to the related record)
            // 3. The superseded policy's CCV_Policy__c field is false (not a CCV)
            const hasSupersededId = !!(policy.VRNA__Superseded_By__c);
            const hasAccessToSuperseded = policy.VRNA__Superseded_By__r != null;
            const isCCV = policy.VRNA__Superseded_By__r?.CCV_Policy__c === true;
            
            // User has access to a valid superseded policy (not CCV)
            const hasSupersededPolicy = hasSupersededId && hasAccessToSuperseded && !isCCV;
            
            // User has superseded ID but cannot access the record (no permission)
            const hasMissingAccess = hasSupersededId && !hasAccessToSuperseded;
            
            // No superseded policy exists at all - renewal is needed
            const needsRenewal = !hasSupersededId;
            
            return {
                ...policy,
                // Use the already transformed data from landing page
                displayPolicyType: getDisplayValue(policy.policyType || policy.VRNA__Policy_Type__c || ''),
                displayAccountName: getDisplayValue(policy.accountName || ''),
                displayCarrierName: getDisplayValue(policy.carrierName || ''),
                displayCarrierLink: policy.carrierLink || '',
                displayPolicyNumber: getDisplayValue(policy.policyNumber || ''),
                hasPolicyNumber: !!(policy.policyNumber && policy.policyNumber.trim() !== ''),
                displayStatus: status,
                displayPrimaryProducer: getDisplayValue(policy.primaryProducer || ''),
                displayAccountManager: getDisplayValue(policy.accountManager || ''),
                // Only show superseded policy's effective date if there's a superseded policy
                displayExpirationDate: hasSupersededPolicy ? (policy.priorExpiredPolicyExpirationDate || '') : '',
                displayFollowUpDate: getDisplayValue(policy.followUpDate || ''),
                displayFollowUpReason: getDisplayValue(policy.followUpReason || ''),
                // Only show renewal premium if there's a superseded policy
                formattedPremium: hasSupersededPolicy && policy.renewalPremium != null ? this.formatCurrency(policy.renewalPremium) : '',
                // Only show premium increase if there's a superseded policy
                showPremiumIncrease: hasSupersededPolicy && policy.premiumIncrease && parseFloat(policy.premiumIncrease) !== 0,
                formattedPremiumIncrease: policy.premiumIncrease ? `${Math.abs(parseFloat(policy.premiumIncrease)).toFixed(2)}%` : '',
                premiumIncreaseTooltip: policy.premiumIncrease ? `${Math.abs(parseFloat(policy.premiumIncrease)).toFixed(2)}% premium change` : '',
                premiumIncreaseClass: this.getPremiumIncreaseClass(policy.premiumIncrease),
                trendingIconClass: this.getTrendingIconClass(policy.premiumIncrease),
                isTrendingUp: this.getIsTrendingUp(policy.premiumIncrease),
                stageClass: this.getStageClass(status),
                statusColor: this.getStatusColor(status),
                payMode: getDisplayValue(policy.payMode || ''),
                hasSupersededPolicy: hasSupersededPolicy,
                hasMissingAccess: hasMissingAccess,
                needsRenewal: needsRenewal,
                // Links
                policyLink: policyLink,
                accountLink: accountLink || policy.accountLink || '',
                producerLink: producerLink,
                accountManagerLink: accountManagerLink
            };
        });
    }

    // Status color mapping
    statusColorMap = {
        'Renewal Prep': { background: '#DEF9F3', color: '#0B827C' },
        'No Renewal Shell': { background: '#E6E9F0', color: '#191919' },
        'Policy Review': { background: '#D4FAD4', color: '#0A5E0E' },
        'Cancelled': { background: '#FEE2E2', color: '#991B1B' },
        'Quoting': { background: '#FCF2CF', color: '#914123' },
        'Submission to Carrier(s)': { background: '#EAF5FE', color: '#107CAD' },
        'Proposal': { background: '#F6F2FB', color: '#7526E3' },
        'Pending': { background: '#FEF1ED', color: '#D83A00' },
        'Lost': { background: '#D1412A', color: '#FFFFFF' },
        'Non-Renewed': { background: '#E6E9F0', color: '#191919' },
        'Renewal': { background: '#C8F4E8', color: '#006B54' },
        'Written (Sold)': { background: '#D4FAD4', color: '#0A5E0E' },
        'Not Written (Not Sold)': { background: '#FEE2E2', color: '#991B1B' },
        'Flat Cancelled': { background: '#edb09c', color: '#923c0a' },
        'Expired': { background: '#FEE2E2', color: '#991B1B' },
        'Submission to Carrier(s)': { background: '#EAF5FE', color: '#107CAD' },
        'Submission To Carrier': { background: '#EAF5FE', color: '#107CAD' },
        'New': { background: '#D0F5E8', color: '#218C5A' },
    };

    getStageClass(status) {
        if (!status) {
            return 'stage-badge stage-default';
        }
        
        const statusMap = {
            'Renewal Prep': 'stage-badge stage-renewal-prep',
            'Policy Review': 'stage-badge stage-policy-review',
            'Quoting': 'stage-badge stage-quoting',
            'Submission To Carrier': 'stage-badge stage-submission',
            'Proposal': 'stage-badge stage-proposal',
            'Pending': 'stage-badge stage-pending',
            'Lost': 'stage-badge stage-lost',
            'Non-Renewed': 'stage-badge stage-non-renewed',
            'Renewal': 'stage-badge stage-renewal',
            'Written (Sold)': 'stage-badge stage-written-sold',
            'Not Written (Not Sold)': 'stage-badge stage-not-written',
            'Flat Cancelled': 'stage-badge stage-flat-cancelled',
            'No Renewal Shell': 'stage-badge stage-no-renewal-shell',
            'Expired': 'stage-badge stage-expired',
            'Cancelled': 'stage-badge stage-cancelled',
            'New': 'stage-badge stage-new',
            'Submission to Carrier(s)': 'stage-badge stage-submission',
        };
        
        return statusMap[status] || 'stage-badge stage-default';
    }

    getStatusColor(status) {
        const color = this.statusColorMap[status]?.color || '#5A5F70';
        return `color: ${color}`;
    }

    getPremiumIncreaseClass(premiumIncrease) {
        if (!premiumIncrease) return '';
        const value = parseFloat(premiumIncrease);
        // Positive values (price increase) use 'percentage-up' (red), negative (price decrease) use 'percentage-down' (green)
        return value >= 0 ? 'percentage-up' : 'percentage-down';
    }

    getTrendingIconClass(premiumIncrease) {
        if (!premiumIncrease) return 'trending-icon trending-up';
        const value = parseFloat(premiumIncrease);
        // Positive values (price increase) use trending-up (red arrow up), negative (price decrease) use trending-down (green arrow down)
        return value >= 0 ? 'trending-icon trending-up' : 'trending-icon trending-down';
    }

    getIsTrendingUp(premiumIncrease) {
        if (!premiumIncrease) return true;
        const value = parseFloat(premiumIncrease);
        // Positive values (price increase) show up arrow, negative (price decrease) show down arrow
        return value >= 0;
    }

    formatCurrency(value) {
        if (!value && value !== 0) return '';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }).format(value);
    }

    get totalPages() {
        return Math.ceil(this.totalCount / this.pageSize) || 1;
    }

    get disablePrevious() {
        return this.pageNumber <= 1;
    }

    get disableNext() {
        return this.pageNumber >= this.totalPages;
    }

    get startRecord() {
        if (this.totalCount === 0) return 0;
        return ((this.pageNumber - 1) * this.pageSize) + 1;
    }

    get endRecord() {
        const end = this.pageNumber * this.pageSize;
        return end > this.totalCount ? this.totalCount : end;
    }

    get isAllSelected() {
        return this.selectAll;
    }

    handleSelectAll(event) {
        this.selectAll = event.target.checked;
        this.selectedRows = new Set();
        
        if (this.selectAll) {
            this.policies.forEach(policy => {
                this.selectedRows.add(policy.Id);
            });
        }

        this.dispatchSelectionEvent();
    }

    handleRowSelect(event) {
        const policyId = event.currentTarget.dataset.id;
        
        if (event.target.checked) {
            this.selectedRows.add(policyId);
        } else {
            this.selectedRows.delete(policyId);
            this.selectAll = false;
        }

        this.dispatchSelectionEvent();
    }

    isRowSelected(policyId) {
        return this.selectedRows.has(policyId);
    }

    dispatchSelectionEvent() {
        const selectedPolicies = this.policies.filter(p => this.selectedRows.has(p.Id));
        this.dispatchEvent(new CustomEvent('rowselection', {
            detail: { selectedRows: selectedPolicies, selectedIds: Array.from(this.selectedRows) }
        }));
    }

    handleCopyPolicyNumber(event) {
        const policyNumber = event.currentTarget.dataset.policy;
        navigator.clipboard.writeText(policyNumber).then(() => {
            // Show success toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Copied!',
                    message: `Policy number ${policyNumber} copied to clipboard`,
                    variant: 'success',
                    mode: 'dismissable'
                })
            );
        }).catch(err => {
            // Show error toast if copy fails
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Failed to copy policy number',
                    variant: 'error',
                    mode: 'dismissable'
                })
            );
        });
    }

    handleActions(event) {
        const policyId = event.currentTarget.dataset.id;
        const policy = this.policies.find(p => p.Id === policyId);
        
        if (policy && policy.VRNA__Superseded_By__c) {
            // Open drawer with superseded policy (user has access)
            this.drawerPolicyId = policy.VRNA__Superseded_By__c;
            this.drawerHasNoAccess = false;
            this.drawerErrorType = '';
        } else {
            // If no superseded policy, dispatch the event as before
            this.dispatchEvent(new CustomEvent('actionclick', {
                detail: { policyId }
            }));
        }
    }

    handleShowAccessRestrictedDrawer(event) {
        event.stopPropagation();
        const policyId = event.currentTarget.dataset.id;
        // Open drawer with the expiring policy ID and flag that user has no access (403 - Access Denied)
        this.drawerPolicyId = policyId;
        this.drawerHasNoAccess = true;
        this.drawerErrorType = '403';
    }

    /**
     * @description Open drawer with a specific error type
     * @param {string} policyId - The policy ID
     * @param {string} errorType - '403', '404', or '500'
     */
    openDrawerWithError(policyId, errorType) {
        this.drawerPolicyId = policyId;
        this.drawerHasNoAccess = true;
        this.drawerErrorType = errorType;
    }

    handleCloseDrawer() {
        this.drawerPolicyId = '';
        this.drawerHasNoAccess = false;
        this.drawerErrorType = '';
    }

    handleRenew(event) {
        const policyId = event.currentTarget.dataset.id;
        
        // Check if renewal policy exists first (same logic as policy header)
        checkPolicyAndRedirect({ policyId: policyId })
            .then((result) => {
                // If renewal policy exists, open it in a new tab
                if (result) {
                    this[NavigationMixin.GenerateUrl]({
                        type: 'standard__recordPage',
                        attributes: {
                            recordId: result,
                            objectApiName: 'VRNA__Policy__c',
                            actionName: 'view'
                        }
                    }).then(url => {
                        window.open(url, '_blank');
                    });
                } else {
                    // No renewal exists, open standard Veruna Renew action in new tab
                    const renewUrl = `/lightning/action/quick/VRNA__Policy__c.VRNA__Renew?objectApiName=VRNA__Policy__c&context=RECORD_DETAIL&recordId=${policyId}`;
                    const newTab = window.open(renewUrl, '_blank');
                    
                    // Poll to check when superseded policy is created, then redirect
                    this.pollForSupersededPolicy(policyId, newTab);
                }
            })
            .catch(error => {
                // Show error drawer instead of toast for better UX
                this.openDrawerWithError(policyId, '500');
            });
    }

    showRefreshMessage() {
        console.log('Dispatching renewalcreated event');
        // Dispatch event to parent to show refresh message
        this.dispatchEvent(new CustomEvent('renewalcreated', {
            detail: { message: 'Renewal created successfully. Please refresh to see the changes.' },
            bubbles: true,
            composed: true
        }));
    }

    pollForSupersededPolicy(policyId, newTab, attempts = 0) {
        const maxAttempts = 30; // Poll for up to 30 seconds (30 attempts * 1 second)
        
        if (attempts >= maxAttempts) {
            console.log('Polling timeout - renewal may still be in progress');
            return;
        }

        // Check if the new tab was closed
        if (newTab && newTab.closed) {
            console.log('New tab was closed');
            return;
        }

        setTimeout(() => {
            console.log(`Polling attempt ${attempts + 1} for policy ${policyId}`);
            getSupersededPolicyId({ policyId: policyId })
                .then((supersededId) => {
                    console.log('Superseded policy ID:', supersededId);
                    if (supersededId) {
                        // Superseded policy found, redirect the new tab to it
                        console.log('Superseded policy found, redirecting...');
                        if (newTab && !newTab.closed) {
                            this[NavigationMixin.GenerateUrl]({
                                type: 'standard__recordPage',
                                attributes: {
                                    recordId: supersededId,
                                    objectApiName: 'VRNA__Policy__c',
                                    actionName: 'view'
                                }
                            }).then(url => {
                                console.log('Redirecting to:', url);
                                newTab.location.href = url;
                            });
                        }
                        
                        // Show refresh message to user
                        console.log('About to show refresh message');
                        this.showRefreshMessage();
                    } else {
                        // Not found yet, continue polling
                        console.log('Superseded policy not found yet, continuing to poll...');
                        this.pollForSupersededPolicy(policyId, newTab, attempts + 1);
                    }
                })
                .catch(error => {
                    console.error('Error polling for superseded policy:', error);
                    // Continue polling despite error
                    this.pollForSupersededPolicy(policyId, newTab, attempts + 1);
                });
        }, 1000); // Poll every 1 second
    }

    handlePreviousPage() {
        if (this.pageNumber > 1) {
            this.pageNumber--;
            this.dispatchPageNavigate();
        }
    }

    handleNextPage() {
        if (this.pageNumber < this.totalPages) {
            this.pageNumber++;
            this.dispatchPageNavigate();
        }
    }

    dispatchPageNavigate() {
        this.dispatchEvent(new CustomEvent('pagenavigate', {
            detail: { pageNumber: this.pageNumber }
        }));
    }

    getTrendingIcon(policy) {
        // Logic to determine trending up or down
        return policy.trendingUp ? 'utility:trending_up' : 'utility:trending_down';
    }

    getTrendingClass(policy) {
        return policy.trendingUp ? 'trending-up' : 'trending-down';
    }

    getStageClass(stage) {
        // Map stage to CSS class for background color
        const stageMap = {
            'Renewing': 'stage-renewing',
            'Pending': 'stage-pending',
            'Expired': 'stage-expired',
            'Active': 'stage-active'
        };
        return stageMap[stage] || 'stage-default';
    }

    /**
     * @description Handle column header click for sorting
     * @param {Event} event - Click event from column header
     */
    handleSort(event) {
        const column = event.currentTarget.dataset.column;
        
        // Only handle sortable columns
        if (!this.sortableColumns.has(column)) {
            return;
        }

        // Toggle direction if same column, otherwise default to ASC
        if (this.sortedBy === column) {
            this.sortDirection = this.sortDirection === 'ASC' ? 'DESC' : 'ASC';
        } else {
            this.sortedBy = column;
            this.sortDirection = 'ASC';
        }

        // Map UI field to database field
        const dbField = this.fieldMapping[column] || column;

        // Dispatch sortchange event to parent
        this.dispatchEvent(new CustomEvent('sortchange', {
            detail: {
                sortBy: dbField,
                sortDirection: this.sortDirection,
                sortFields: dbField
            }
        }));
    }

    /**
     * @description Get sort icon class based on current sort state
     * @param {string} column - Column name to check
     * @returns {string} CSS class for sort icon
     */
    getSortIconClass(column) {
        if (this.sortedBy !== column) {
            return 'sort-icon sort-icon-inactive';
        }
        return this.sortDirection === 'ASC' ? 'sort-icon sort-icon-asc' : 'sort-icon sort-icon-desc';
    }

    /**
     * @description Check if column is currently sorted
     * @param {string} column - Column name to check
     * @returns {boolean} True if column is sorted
     */
    isColumnSorted(column) {
        return this.sortedBy === column;
    }

    /**
     * @description Check if column is sortable
     * @param {string} column - Column name to check
     * @returns {boolean} True if column is sortable
     */
    isColumnSortable(column) {
        return this.sortableColumns.has(column);
    }

    // Getters for template - header cell classes
    get policyTypeHeaderClass() {
        return this.sortableColumns.has('policyType') ? 'header-cell checkbox-cell sortable' : 'header-cell checkbox-cell';
    }

    get policyNumberHeaderClass() {
        return this.sortableColumns.has('policyNumber') ? 'header-cell policy-number-cell sortable' : 'header-cell policy-number-cell';
    }

    get stageHeaderClass() {
        return this.sortableColumns.has('stage') ? 'header-cell stage-cell sortable' : 'header-cell stage-cell';
    }

    get premiumHeaderClass() {
        return this.sortableColumns.has('renewalPremium') ? 'header-cell premium-cell sortable' : 'header-cell premium-cell';
    }

    get followUpHeaderClass() {
        return this.sortableColumns.has('followUpDate') ? 'header-cell followup-cell sortable' : 'header-cell followup-cell';
    }

    get producerHeaderClass() {
        return this.sortableColumns.has('producer') ? 'header-cell producer-cell sortable' : 'header-cell producer-cell';
    }

    get payModeHeaderClass() {
        return this.sortableColumns.has('payMode') ? 'header-cell payment-mode-cell sortable' : 'header-cell payment-mode-cell';
    }

    // Getters for sort icons visibility and direction
    get showPolicyTypeSortIcon() {
        return this.sortableColumns.has('policyType');
    }

    get showPolicyNumberSortIcon() {
        return this.sortableColumns.has('policyNumber');
    }

    get showStageSortIcon() {
        return this.sortableColumns.has('stage');
    }

    get showPremiumSortIcon() {
        return this.sortableColumns.has('renewalPremium');
    }

    get showFollowUpSortIcon() {
        return this.sortableColumns.has('followUpDate');
    }

    get showProducerSortIcon() {
        return this.sortableColumns.has('producer');
    }

    get showPayModeSortIcon() {
        return this.sortableColumns.has('payMode');
    }

    // Sort direction getters for each column
    get policyTypeSortDirection() {
        return this.sortedBy === 'policyType' ? this.sortDirection : 'NONE';
    }

    get policyNumberSortDirection() {
        return this.sortedBy === 'policyNumber' ? this.sortDirection : 'NONE';
    }

    get stageSortDirection() {
        return this.sortedBy === 'stage' ? this.sortDirection : 'NONE';
    }

    get premiumSortDirection() {
        return this.sortedBy === 'renewalPremium' ? this.sortDirection : 'NONE';
    }

    get followUpSortDirection() {
        return this.sortedBy === 'followUpDate' ? this.sortDirection : 'NONE';
    }

    get producerSortDirection() {
        return this.sortedBy === 'producer' ? this.sortDirection : 'NONE';
    }

    get payModeSortDirection() {
        return this.sortedBy === 'payMode' ? this.sortDirection : 'NONE';
    }

    /**
     * @description Public API to reset sort state
     */
    @api
    resetSortState() {
        this.sortedBy = '';
        this.sortDirection = 'ASC';
    }
}
