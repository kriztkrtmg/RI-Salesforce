/**
 * @description Custom Cancellation Table Component
 * @author Renegade
 * @group Cancellation Pipeline
 */
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_customCancellationTable extends LightningElement {
    @api policies = [];
    @api loading = false;
    @api totalCount = 0;
    @api pageSize = 25;
    @api pageNumber = 1;

    @track selectedRows = new Set();
    @track selectAll = false;
    @track drawerPolicyId = '';
    @track drawerDefaultTab = 'activities'; // 'activities' for remarket, 'policySummary' for cancelled
    @track isCancelledPolicyDrawer = false; // true when opening cancelled policy directly
    @track openDropdownId = null;

    // Sorting state
    @track sortedBy = '';
    @track sortDirection = 'ASC';

    // Field mapping from UI column names to database field names
    fieldMapping = {
        'policyType': 'VRNA__Policy_Type__c',
        'accountName': 'VRNA__Account__r.Name',
        'policyNumber': 'VRNA__Policy_Number__c',
        'carrierName': 'VRNA__Billing_Company__r.Name',
        'status': 'VRNA__Status__c',
        'cancellationDate': 'VRNA__Cancellation_Date__c',
        'cancellationReason': 'Latest_Cancellation_Reason__c',
        'cancelledPremium': 'VRNA__Initial_Premium_Amount__c',
        'producer': 'VRNA__Primary_Producer__r.Name',
        'accountManager': 'VRNA__Account_Manager__r.Name'
    };

    // Sortable columns configuration
    sortableColumns = new Set([
        'policyType',
        'policyNumber',
        'status',
        'cancellationDate',
        'cancelledPremium',
        'producer'
    ]);

    connectedCallback() {
        // Add click listener to close dropdown when clicking outside
        this._handleOutsideClick = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this._handleOutsideClick);
    }

    disconnectedCallback() {
        // Remove click listener
        document.removeEventListener('click', this._handleOutsideClick);
    }

    handleOutsideClick(event) {
        // Close dropdown if clicking outside
        const dropdown = this.template.querySelector('.actions-dropdown-container');
        if (dropdown && !dropdown.contains(event.target)) {
            this.openDropdownId = null;
        }
    }

    // Status color map for matching text colors to status badge colors
    statusColorMap = {
        'Pending Cancellation': { background: '#FCF2CF', color: '#914123' },
        'Flat Cancelled': { background: '#F9E4D2', color: '#D1412A' },
        'Cancelled': { background: '#FEE2E2', color: '#991B1B' }
    };

    get hasPolicies() {
        return this.policies && this.policies.length > 0;
    }

    get formattedPolicies() {
        if (!this.policies || this.policies.length === 0) {
            return [];
        }
        
        return this.policies.map(policy => {
            const status = policy.VRNA__Status__c || '';
            // Use the already formatted date from landing page for display
            const cancellationDateDisplay = policy.VRNA__Cancellation_Date__c || '';
            
            // Helper function to get display value
            const getDisplayValue = (value) => {
                return (value && value.trim() !== '') ? value : '';
            };
            
            // Get raw date for time calculation (check if there's a raw date field, otherwise parse the formatted one)
            let rawCancellationDate = policy.VRNA__Cancellation_Date__c;
            // If the date is already formatted (contains comma), we need to parse it back
            // Otherwise, it's likely in YYYY-MM-DD format
            if (rawCancellationDate && rawCancellationDate.includes(',')) {
                // It's formatted, parse it
                rawCancellationDate = new Date(rawCancellationDate);
            } else if (rawCancellationDate && rawCancellationDate.match(/^\d{4}-\d{2}-\d{2}$/)) {
                // It's in YYYY-MM-DD format, use as is
                rawCancellationDate = rawCancellationDate;
            }
            
            // Build links for policy and account
            const policyLink = policy.Id ? `/lightning/r/VRNA__Policy__c/${policy.Id}/view` : '';
            const accountId = policy.VRNA__Account__c;
            const accountLink = accountId ? `/lightning/r/Account/${accountId}/view` : '';
            
            // Check if there's a superseding policy AND it's not a CCV policy
            // A policy has a valid superseding policy if:
            // 1. VRNA__Superseded_By__c exists
            // 2. The superseding policy's CCV_Policy__c field is false (not a CCV/shell)
            const isCCV = policy.VRNA__Superseded_By__r?.CCV_Policy__c === true;
            const hasSupersedingPolicy = !!(policy.VRNA__Superseded_By__c) && !isCCV;
            
            // Format policy type with expiration date (similar to renewal pipeline)
            const policyType = getDisplayValue(policy.policyType || policy.VRNA__Policy_Type__c || '');
            const expirationDate = policy.VRNA__Expiration_Date__c 
                ? this.formatDate(policy.VRNA__Expiration_Date__c)
                : '';
            const displayPolicyTypeWithDate = expirationDate 
                ? `${policyType} - ${expirationDate}`
                : policyType;
            
            return {
                ...policy,
                displayPolicyType: displayPolicyTypeWithDate,
                displayAccountName: getDisplayValue(policy.accountName || policy.VRNA__Account__r?.Name || ''),
                displayPolicyNumber: policy.VRNA__Policy_Number__c || '',
                displayCarrierName: policy.billingCompany || policy.VRNA__Billing_Company__r?.Name || '',
                displayCarrierLink: policy.VRNA__Billing_Company__r?.Carrier_Portal_URL__c || '',
                displayStatus: status,
                displayCancellationDate: cancellationDateDisplay,
                displayCancellationReason: policy.cancellationType || policy.Latest_Cancellation_Reason__c || '',
                displayCancelledPremium: this.formatCurrency(policy.VRNA__Initial_Premium_Amount__c),
                displayPrimaryProducer: getDisplayValue(policy.primaryProducer || policy.VRNA__Primary_Producer__r?.Name || ''),
                displayAccountManager: getDisplayValue(policy.accountManager || policy.VRNA__Account_Manager__r?.Name || ''),
                producerLink: policy.VRNA__Primary_Producer__c ? `/lightning/r/User/${policy.VRNA__Primary_Producer__c}/view` : '',
                accountManagerLink: policy.VRNA__Account_Manager__c ? `/lightning/r/User/${policy.VRNA__Account_Manager__c}/view` : '',
                statusClass: this.getStatusClass(status),
                statusTimeIndicator: this.getStatusTimeIndicator(status, rawCancellationDate),
                statusColor: this.getStatusColor(status),
                policyLink: policy.policyLink || policyLink,
                accountLink: policy.accountLink || accountLink,
                hasSupersedingPolicy: hasSupersedingPolicy,
                showDropdown: this.openDropdownId === policy.Id
            };
        });
    }

    getStatusClass(status) {
        if (!status) {
            return 'status-badge status-default';
        }

        const statusMap = {
            'Pending Cancellation': 'status-badge status-pending-cancellation',
            'Flat Cancelled': 'status-badge status-flat-cancelled',
            'Cancelled': 'status-badge status-cancelled'
        };

        return statusMap[status] || 'status-badge status-default';
    }

    getStatusColor(status) {
        const color = this.statusColorMap[status]?.color || '#5A5F70';
        return `color: ${color}`;
    }

    getStatusTimeIndicator(status, cancellationDate) {
        if (!cancellationDate) return '';
        
        try {
            // Handle both date string formats (YYYY-MM-DD or formatted date strings like "10 Jan, 2026")
            let cancelDate;
            if (typeof cancellationDate === 'string') {
                // If it's already formatted (e.g., "10 Jan, 2026"), parse it
                if (cancellationDate.includes(',')) {
                    // Parse formatted date like "10 Jan, 2026"
                    cancelDate = new Date(cancellationDate);
                } else if (cancellationDate.match(/^\d{4}-\d{2}-\d{2}$/)) {
                    // If it's YYYY-MM-DD format, add time to avoid timezone issues
                    cancelDate = new Date(cancellationDate + 'T00:00:00');
                } else {
                    // Try parsing as-is
                    cancelDate = new Date(cancellationDate);
                }
            } else {
                cancelDate = new Date(cancellationDate);
            }
            
            // Check if date is valid
            if (isNaN(cancelDate.getTime())) {
                return '';
            }
            
            const today = new Date();
            today.setHours(0, 0, 0, 0);
            cancelDate.setHours(0, 0, 0, 0);
            
            const diffTime = today - cancelDate;
            const diffDays = Math.floor(diffTime / (1000 * 60 * 60 * 24));
            
            if (status === 'Pending Cancellation') {
                // For pending, show days until cancellation (negative diffDays means future)
                const daysUntil = -diffDays;
                if (daysUntil > 0) {
                    return `In ${daysUntil} ${daysUntil === 1 ? 'day' : 'days'}`;
                } else if (daysUntil === 0) {
                    return 'Today';
                } else {
                    const overdueDays = Math.abs(daysUntil);
                    return `Overdue ${overdueDays} ${overdueDays === 1 ? 'day' : 'days'}`;
                }
            } else {
                // For cancelled/flat cancelled, show days since cancellation
                if (diffDays === null || diffDays === undefined || diffDays === 0) {
                    return 'Today';
                } else if (diffDays === 1) {
                    return 'Since 1 day';
                } else {
                    return `Since ${diffDays} days`;
                }
            }
        } catch (error) {
            console.error('Error calculating status time indicator:', error);
            return '';
        }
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

    /**
     * @description Formats a date string for display (similar to renewal pipeline)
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

    handleToggleDropdown(event) {
        event.stopPropagation();
        const policyId = event.currentTarget.dataset.id;
        
        // Toggle dropdown: close if already open, open if closed
        if (this.openDropdownId === policyId) {
            this.openDropdownId = null;
        } else {
            this.openDropdownId = policyId;
        }
    }

    handleActions(event) {
        const policyId = event.currentTarget.dataset.id;
        const policy = this.policies.find(p => p.Id === policyId);
        
        if (!policy) {
            return;
        }
        
        // Check if policy has a superseding policy and it's not a CCV (shell) policy
        const isCCV = policy.VRNA__Superseded_By__r?.CCV_Policy__c === true;
        const hasValidRemarketPolicy = !!(policy.VRNA__Superseded_By__c) && !isCCV;
        
        if (hasValidRemarketPolicy) {
            // Cancelled policy WITH remarket opportunity:
            // Open the remarket policy in drawer, show Activities tab
            this.drawerPolicyId = policy.VRNA__Superseded_By__c;
            this.drawerDefaultTab = 'activities';
            this.isCancelledPolicyDrawer = false;
        } else {
            // Cancelled policy WITHOUT remarket shell:
            // Open the cancelled policy directly in drawer, show Policy Summary tab
            this.drawerPolicyId = policyId;
            this.drawerDefaultTab = 'policySummary';
            this.isCancelledPolicyDrawer = true;
        }
    }

    handleCloseDrawer() {
        this.drawerPolicyId = '';
        this.drawerDefaultTab = 'activities';
        this.isCancelledPolicyDrawer = false;
    }

    handleReinstate(event) {
        event.stopPropagation();
        const policyId = event.currentTarget.dataset.id;
        this.openDropdownId = null; // Close dropdown
        this.dispatchEvent(new CustomEvent('reinstate', {
            detail: { policyId }
        }));
    }

    handleRemarket(event) {
        event.stopPropagation();
        const policyId = event.currentTarget.dataset.id;
        this.openDropdownId = null; // Close dropdown
        this.dispatchEvent(new CustomEvent('remarket', {
            detail: { policyId }
        }));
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

    // Getters for template - header cell classes
    get policyTypeHeaderClass() {
        return this.sortableColumns.has('policyType') ? 'header-cell checkbox-cell sortable' : 'header-cell checkbox-cell';
    }

    get policyNumberHeaderClass() {
        return this.sortableColumns.has('policyNumber') ? 'header-cell policy-number-cell sortable' : 'header-cell policy-number-cell';
    }

    get statusHeaderClass() {
        return this.sortableColumns.has('status') ? 'header-cell status-cell sortable' : 'header-cell status-cell';
    }

    get cancellationDateHeaderClass() {
        return this.sortableColumns.has('cancellationDate') ? 'header-cell cancellation-cell sortable' : 'header-cell cancellation-cell';
    }

    get premiumHeaderClass() {
        return this.sortableColumns.has('cancelledPremium') ? 'header-cell premium-cell sortable' : 'header-cell premium-cell';
    }

    get producerHeaderClass() {
        return this.sortableColumns.has('producer') ? 'header-cell producer-cell sortable' : 'header-cell producer-cell';
    }

    // Getters for sort icons visibility
    get showPolicyTypeSortIcon() {
        return this.sortableColumns.has('policyType');
    }

    get showPolicyNumberSortIcon() {
        return this.sortableColumns.has('policyNumber');
    }

    get showStatusSortIcon() {
        return this.sortableColumns.has('status');
    }

    get showCancellationDateSortIcon() {
        return this.sortableColumns.has('cancellationDate');
    }

    get showPremiumSortIcon() {
        return this.sortableColumns.has('cancelledPremium');
    }

    get showProducerSortIcon() {
        return this.sortableColumns.has('producer');
    }

    // Sort direction getters for each column
    get policyTypeSortDirection() {
        return this.sortedBy === 'policyType' ? this.sortDirection : 'NONE';
    }

    get policyNumberSortDirection() {
        return this.sortedBy === 'policyNumber' ? this.sortDirection : 'NONE';
    }

    get statusSortDirection() {
        return this.sortedBy === 'status' ? this.sortDirection : 'NONE';
    }

    get cancellationDateSortDirection() {
        return this.sortedBy === 'cancellationDate' ? this.sortDirection : 'NONE';
    }

    get premiumSortDirection() {
        return this.sortedBy === 'cancelledPremium' ? this.sortDirection : 'NONE';
    }

    get producerSortDirection() {
        return this.sortedBy === 'producer' ? this.sortDirection : 'NONE';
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

