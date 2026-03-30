/**
 * @description Custom Cancellation Table Component
 * @author Renegade
 * @group Cancellation Pipeline
 */
import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
// localStorage key for persisting column widths
const COLUMN_WIDTHS_STORAGE_KEY = 'ri_cancellationPipelineColumnWidths';

const DEFAULT_COLUMN_WIDTHS = {
    policyType: 200,
    policyNumber: 180,
    noticeReceivedDate: 185,
    status: 185,
    cancelledPremium: 160,
    producer: 160,
    followUp: 185,
    lostReason: 160,
    remarketStatus: 150,
    actions: 130
};

const MIN_COLUMN_WIDTHS = {
    policyType: 180,
    policyNumber: 170,
    noticeReceivedDate: 185,
    status: 185,
    cancelledPremium: 160,
    producer: 140,
    followUp: 185,
    lostReason: 130,
    remarketStatus: 130,
    actions: 120
};

export default class Ri_customCancellationTable extends LightningElement {
    @api policies = [];
    @api loading = false;
    @api totalCount = 0;
    @api pageSize = 25;
    @api pageNumber = 1;

    @track selectedRows = new Set();
    @track selectAll = false;
    @track supersededPolicyId = '';
    @track drawerContext = '';
    @track drawerOriginalPolicyName = '';
    @track followUpPolicyId = '';
    @track openDropdownId = null;

    // Sorting state — default matches parent's initial sort (notice received date ascending)
    @track sortedBy = '';
    @track sortDirection = '';

    // Column resize state
    @track columnWidths = { ...DEFAULT_COLUMN_WIDTHS };
    @track isResizing = false;
    _currentResizeColumn = null;
    _startX = 0;
    _startWidth = 0;
    _boundHandleResizeMove = null;
    _boundHandleResizeEnd = null;
    _resizeObserver = null;
    _containerWidth = 0;
    _justFinishedResizing = false;
    _hasPersistedWidths = false;

    // Field mapping from UI column names to database field names
    fieldMapping = {
        'policyType': 'VRNA__Policy_Type__c',
        'accountName': 'VRNA__Account__r.Name',
        'policyNumber': 'VRNA__Policy_Number__c',
        'carrierName': 'VRNA__Billing_Company__r.Name',
        'noticeReceivedDate': 'Cancellation_Notice_Received_Date__c',
        'status': 'VRNA__Status__c',
        'cancellationDate': 'VRNA__Cancellation_Date__c',
        'cancellationReason': 'Latest_Cancellation_Reason__c',
        'cancelledPremium': 'VRNA__Initial_Premium_Amount__c',
        'producer': 'VRNA__Primary_Producer__r.Name',
        'accountManager': 'VRNA__Account_Manager__r.Name',
        'remarketStatus': 'VRNA__Superseded_By__r.VRNA__Status__c',
        'followUpDate': 'Cancellation_Policy_Follow_Up_Date__c',
    };

    // Sortable columns configuration
    sortableColumns = new Set([
        'policyType',
        'noticeReceivedDate',
        'cancellationDate',
        'cancelledPremium',
        'producer',
        'followUpDate'
    ]);

    connectedCallback() {
        // Add click listener to close dropdown when clicking outside
        this._handleOutsideClick = this.handleOutsideClick.bind(this);
        document.addEventListener('click', this._handleOutsideClick);
        // Column resize setup
        this._boundHandleResizeMove = this.handleResizeMove.bind(this);
        this._boundHandleResizeEnd = this.handleResizeEnd.bind(this);
        this.loadColumnWidthsFromStorage();
    }

    renderedCallback() {
        this.setupResizeObserver();
    }

    disconnectedCallback() {
        // Remove click listener
        document.removeEventListener('click', this._handleOutsideClick);
        // Column resize cleanup
        this.cleanupResizeListeners();
        this.teardownResizeObserver();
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

    // Remarket status color map matching renewal pipeline's statusColorMap
    remarketStatusColorMap = {
        'Renewal Prep': { color: '#0B827C' },
        'No Remarket Shell': { color: '#191919' },
        'CCV Remarket Shell': { color: '#191919' },
        'Access Restricted': { color: '#191919' },
        'Status Unknown': { color: '#191919' },
        'Policy Review': { color: '#0A5E0E' },
        'Cancelled': { color: '#991B1B' },
        'Quoting': { color: '#914123' },
        'Submission To Carrier': { color: '#107CAD' },
        'Submission to Carrier(s)': { color: '#107CAD' },
        'Proposal': { color: '#7526E3' },
        'Pending': { color: '#D83A00' },
        'Pending Cancellation': { color: '#991B1B' },
        'Lost': { color: '#FFFFFF' },
        'Non-Renewed': { color: '#191919' },
        'Renewal': { color: '#006B54' },
        'Renewed': { color: '#006B54' },
        'Written (Sold)': { color: '#0A5E0E' },
        'Not Written (Not Sold)': { color: '#B91C1C' },
        'Flat Cancelled': { color: '#923c0a' },
        'New': { color: '#218C5A' },
        'Expired': { color: '#991B1B' },
        'Pre-Qualification': { color: '#0B827C' }
    };

    // ==========================================
    // Column Width Style Getters
    // ==========================================

    get policyTypeColumnStyle() {
        return `width: ${this.columnWidths.policyType}px; min-width: ${MIN_COLUMN_WIDTHS.policyType}px; flex: none;`;
    }
    get policyNumberColumnStyle() {
        return `width: ${this.columnWidths.policyNumber}px; min-width: ${MIN_COLUMN_WIDTHS.policyNumber}px; flex: none;`;
    }
    get noticeReceivedDateColumnStyle() {
        return `width: ${this.columnWidths.noticeReceivedDate}px; min-width: ${MIN_COLUMN_WIDTHS.noticeReceivedDate}px; flex: none;`;
    }
    get statusColumnStyle() {
        return `width: ${this.columnWidths.status}px; min-width: ${MIN_COLUMN_WIDTHS.status}px; flex: none;`;
    }
    get remarketStatusColumnStyle() {
        return `width: ${this.columnWidths.remarketStatus}px; min-width: ${MIN_COLUMN_WIDTHS.remarketStatus}px; flex: none;`;
    }
    get cancelledPremiumColumnStyle() {
        return `width: ${this.columnWidths.cancelledPremium}px; min-width: ${MIN_COLUMN_WIDTHS.cancelledPremium}px; flex: none;`;
    }
    get producerColumnStyle() {
        return `width: ${this.columnWidths.producer}px; min-width: ${MIN_COLUMN_WIDTHS.producer}px; flex: none;`;
    }
    get followUpColumnStyle() {
        return `width: ${this.columnWidths.followUp}px; min-width: ${MIN_COLUMN_WIDTHS.followUp}px; flex: none;`;
    }
    get lostReasonColumnStyle() {
        return `width: ${this.columnWidths.lostReason}px; min-width: ${MIN_COLUMN_WIDTHS.lostReason}px; flex: none;`;
    }
    get actionsColumnStyle() {
        return `width: ${this.columnWidths.actions}px; min-width: ${MIN_COLUMN_WIDTHS.actions}px; flex: none;`;
    }
    get tableContainerClass() {
        return this.isResizing ? 'custom-table-container resizing' : 'custom-table-container';
    }
    get tableContentStyle() {
        const totalWidth = Object.values(this.columnWidths).reduce((sum, width) => sum + width, 0);
        return `min-width: ${totalWidth}px; width: 100%;`;
    }

    // ==========================================
    // Auto-Fit / Responsive Column Sizing
    // ==========================================

    setupResizeObserver() {
        const scrollContainer = this.template.querySelector('.table-scroll-container');
        if (!scrollContainer) {
            this.teardownResizeObserver();
            return;
        }
        if (this._resizeObserver) return;
        this._resizeObserver = new ResizeObserver((entries) => {
            for (const entry of entries) {
                const newWidth = entry.contentRect.width;
                if (newWidth > 0 && Math.abs(newWidth - this._containerWidth) > 1) {
                    this._containerWidth = newWidth;
                    if (!this._hasPersistedWidths) {
                        // No user-defined widths: always auto-fit
                        this.fitColumnsToContainer();
                    } else {
                        // User has custom widths: only expand to fill extra space, never shrink
                        const totalColumnWidth = Object.values(this.columnWidths).reduce((sum, w) => sum + w, 0);
                        if (this._containerWidth > totalColumnWidth) {
                            this.fitColumnsToContainer();
                        }
                    }
                }
            }
        });
        this._resizeObserver.observe(scrollContainer);
    }

    teardownResizeObserver() {
        if (this._resizeObserver) {
            this._resizeObserver.disconnect();
            this._resizeObserver = null;
        }
    }

    fitColumnsToContainer() {
        if (this._containerWidth <= 0 || this.isResizing) return;
        const columns = Object.keys(this.columnWidths);
        const totalColumnWidth = columns.reduce((sum, col) => sum + this.columnWidths[col], 0);
        if (totalColumnWidth <= 0) return;
        if (Math.abs(this._containerWidth - totalColumnWidth) <= 2) return;
        const scaleFactor = this._containerWidth / totalColumnWidth;
        const newWidths = {};
        let totalNewWidth = 0;
        columns.forEach(col => {
            const scaled = Math.round(this.columnWidths[col] * scaleFactor);
            const minWidth = MIN_COLUMN_WIDTHS[col] || 100;
            newWidths[col] = Math.max(minWidth, scaled);
            totalNewWidth += newWidths[col];
        });
        const remainder = Math.round(this._containerWidth - totalNewWidth);
        if (remainder !== 0) {
            const adjustableCol = columns.reduce((best, col) => {
                const room = newWidths[col] - (MIN_COLUMN_WIDTHS[col] || 100);
                const bestRoom = newWidths[best] - (MIN_COLUMN_WIDTHS[best] || 100);
                return room > bestRoom ? col : best;
            });
            newWidths[adjustableCol] = Math.max(
                MIN_COLUMN_WIDTHS[adjustableCol] || 100,
                newWidths[adjustableCol] + remainder
            );
        }
        this.columnWidths = newWidths;
    }

    // ==========================================
    // Column Resize Handlers
    // ==========================================

    handleResizeStart(event) {
        event.preventDefault();
        event.stopPropagation();
        const column = event.currentTarget.dataset.column;
        if (!column) return;
        this.isResizing = true;
        this._currentResizeColumn = column;
        this._startX = event.clientX || (event.touches && event.touches[0]?.clientX) || 0;
        this._startWidth = this.columnWidths[column];
        document.addEventListener('mousemove', this._boundHandleResizeMove);
        document.addEventListener('mouseup', this._boundHandleResizeEnd);
        document.addEventListener('touchmove', this._boundHandleResizeMove, { passive: false });
        document.addEventListener('touchend', this._boundHandleResizeEnd);
    }

    handleResizeMove(event) {
        if (!this.isResizing || !this._currentResizeColumn) return;
        event.preventDefault();
        const currentX = event.clientX || (event.touches && event.touches[0]?.clientX) || 0;
        const diff = currentX - this._startX;
        const minWidth = MIN_COLUMN_WIDTHS[this._currentResizeColumn] || 100;
        const newWidth = Math.max(minWidth, this._startWidth + diff);
        this.columnWidths = { ...this.columnWidths, [this._currentResizeColumn]: newWidth };
    }

    handleResizeEnd() {
        if (!this.isResizing) return;
        this.cleanupResizeListeners();
        this.isResizing = false;
        this._currentResizeColumn = null;
        this._startX = 0;
        this._startWidth = 0;
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._justFinishedResizing = true;
        setTimeout(() => { this._justFinishedResizing = false; }, 0);
        this.saveColumnWidthsToStorage();
    }

    cleanupResizeListeners() {
        document.removeEventListener('mousemove', this._boundHandleResizeMove);
        document.removeEventListener('mouseup', this._boundHandleResizeEnd);
        document.removeEventListener('touchmove', this._boundHandleResizeMove);
        document.removeEventListener('touchend', this._boundHandleResizeEnd);
    }

    // ==========================================
    // localStorage Persistence
    // ==========================================

    saveColumnWidthsToStorage() {
        try {
            localStorage.setItem(COLUMN_WIDTHS_STORAGE_KEY, JSON.stringify(this.columnWidths));
            this._hasPersistedWidths = true;
        } catch (e) { /* noop */ }
    }

    loadColumnWidthsFromStorage() {
        try {
            const saved = localStorage.getItem(COLUMN_WIDTHS_STORAGE_KEY);
            if (saved) {
                this.columnWidths = { ...DEFAULT_COLUMN_WIDTHS, ...JSON.parse(saved) };
                this._hasPersistedWidths = true;
            }
        } catch (e) { this.columnWidths = { ...DEFAULT_COLUMN_WIDTHS }; }
    }

    @api
    resetColumnWidths() {
        this.columnWidths = { ...DEFAULT_COLUMN_WIDTHS };
        this._hasPersistedWidths = false;
        this.saveColumnWidthsToStorage();
        this.fitColumnsToContainer();
    }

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
            // 1. VRNA__Superseded_By__c exists (the lookup ID)
            // 2. VRNA__Superseded_By__r exists (user has access to the related record)
            // 3. The superseding policy's CCV_Policy__c field is false (not a CCV/shell)
            const hasSupersededId = !!(policy.VRNA__Superseded_By__c);
            const hasAccessToSuperseded = policy.VRNA__Superseded_By__r != null;
            const isCCV = policy.VRNA__Superseded_By__r?.CCV_Policy__c === true;
            
            // User has access to a valid superseding policy (not CCV)
            const hasSupersedingPolicy = hasSupersededId && hasAccessToSuperseded && !isCCV;
            
            // User has superseded ID but cannot access the record (no permission)
            const hasMissingAccess = hasSupersededId && !hasAccessToSuperseded;
            
            // Format policy type with expiration date (similar to renewal pipeline)
            const policyType = getDisplayValue(policy.policyType || policy.VRNA__Policy_Type__c || '');
            const expirationDate = policy.VRNA__Expiration_Date__c 
                ? this.formatDate(policy.VRNA__Expiration_Date__c)
                : '';
            const displayPolicyTypeWithDate = expirationDate 
                ? `${policyType} - ${expirationDate}`
                : policyType;
            
            const noticeReceivedDate = policy.Cancellation_Notice_Received_Date__c
                ? this.formatDate(policy.Cancellation_Notice_Received_Date__c)
                : '';

            const showNoRemarketIndicator = !hasSupersededId &&
                (status === 'Cancelled' || status === 'Flat Cancelled');

            // Remarket Status column logic
            // hasRemarketShell: true only when a non-CCV superseding policy exists
            // Priority order: no ID → no shell | missing access → Access Restricted | CCV → no shell | else → show status
            let hasRemarketShell;
            let remarketStatusValue;

            if (!hasSupersededId) {
                hasRemarketShell = false;
                remarketStatusValue = null;
            } else if (hasMissingAccess) {
                hasRemarketShell = true;
                remarketStatusValue = 'Access Restricted';
            } else if (isCCV) {
                hasRemarketShell = false;
                remarketStatusValue = 'CCV Remarket Shell';
            } else {
                hasRemarketShell = true;
                remarketStatusValue = policy.VRNA__Superseded_By__r?.VRNA__Status__c || 'Status Unknown';
            }

            const displayRemarketStatus = hasRemarketShell ? remarketStatusValue : (remarketStatusValue || 'No Remarket Shell');
            const remarketEffectiveDate = hasRemarketShell && policy.remarketEffectiveDate
                ? this.formatRemarketStatusDate(policy.remarketEffectiveDate, displayRemarketStatus)
                : '';

            return {
                ...policy,
                displayPolicyType: displayPolicyTypeWithDate,
                displayAccountName: getDisplayValue(policy.accountName || policy.VRNA__Account__r?.Name || ''),
                displayPolicyNumber: policy.VRNA__Policy_Number__c || '',
                displayCarrierName: policy.billingCompany || policy.VRNA__Billing_Company__r?.Name || '',
                displayCarrierLink: policy.VRNA__Billing_Company__r?.Carrier_Portal_URL__c || '',
                displayNoticeReceivedDate: noticeReceivedDate,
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
                statusDateLine: this.getStatusDateLine(cancellationDateDisplay, this.getStatusTimeIndicator(status, rawCancellationDate)),
                statusColor: this.getStatusColor(status),
                policyLink: policy.policyLink || policyLink,
                accountLink: policy.accountLink || accountLink,
                hasSupersededId: hasSupersededId,
                hasSupersedingPolicy: hasSupersedingPolicy,
                hasMissingAccess: hasMissingAccess,
                showNoRemarketIndicator: showNoRemarketIndicator,
                hasRemarketShell: hasRemarketShell,
                displayRemarketStatus: displayRemarketStatus,
                displayRemarketEffectiveDate: remarketEffectiveDate,
                remarketStatusColor: this.getRemarketStatusColor(displayRemarketStatus),
                displayFollowUpDate: policy.Cancellation_Policy_Follow_Up_Date__c
                    ? this.formatDate(policy.Cancellation_Policy_Follow_Up_Date__c)
                    : '',
                displayFollowUpReason: policy.Cancellation_Policy_Follow_Up_Reason__c || '',
                displayLostReason: policy.Lost_Reason__c || '',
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

    getRemarketStatusColor(status) {
        const color = this.remarketStatusColorMap[status]?.color || '#5A5F70';
        return `color: ${color}`;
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

    getStatusDateLine(cancellationDate, timeIndicator) {
        if (!cancellationDate && !timeIndicator) return '';
        if (cancellationDate && timeIndicator) return `${cancellationDate} | ${timeIndicator}`;
        return cancellationDate || timeIndicator;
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

    /**
     * @description Formats a remarket effective date with contextual text (matching renewal pipeline's formatStatusDate)
     * @param {string} dateString - The date string in YYYY-MM-DD format
     * @param {string} status - The remarket status value
     * @returns {string} Formatted date with contextual suffix
     */
    formatRemarketStatusDate(dateString, status) {
        if (!dateString) return '';

        // Parse YYYY-MM-DD directly to avoid timezone conversion
        const [year, month, day] = dateString.split('-').map(Number);
        const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        const formattedDate = `${months[month - 1]} ${String(day).padStart(2, '0')}, ${year}`;

        // For terminal statuses: show date only
        if (status === 'Lost' || status === 'Not Written (Not Sold)' || status === 'Cancelled' ||
            status === 'Flat Cancelled' || status === 'Expired') {
            return formattedDate;
        }

        // For renewed/written/non-renewed statuses: show date only
        if (status === 'Renewal' || status === 'Renewed' || status === 'New' ||
            status === 'Non-Renewed' || status === 'Pending Cancellation') {
            return formattedDate;
        }

        // Calculate diff in days using UTC to avoid DST issues
        const dateUtc = Date.UTC(year, month - 1, day);
        const now = new Date();
        const todayUtc = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
        const diffDays = Math.round((dateUtc - todayUtc) / (1000 * 60 * 60 * 24));

        // For active statuses: show date with time context
        if (diffDays > 0) {
            return `${formattedDate} | Effective In ${diffDays} D`;
        } else if (diffDays < 0) {
            return `${formattedDate} | Overdue`;
        }
        return `${formattedDate} | Today`;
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

        if (policy.VRNA__Superseded_By__c) {
            this.supersededPolicyId = policy.VRNA__Superseded_By__c;
            this.drawerContext = 'remarket';
            this.drawerOriginalPolicyName = policy.VRNA__Policy_Number__c || '';
            // Follow-up always targets the original cancelled policy
            this.followUpPolicyId = policy.Id;
        } else {
            this.supersededPolicyId = policyId;
            this.drawerContext = 'cancelled-no-remarket';
            this.drawerOriginalPolicyName = '';
            // Follow-up targets the cancelled policy itself
            this.followUpPolicyId = policy.Id;
        }
    }

    handleCloseDrawer() {
        this.supersededPolicyId = '';
        this.drawerContext = '';
        this.drawerOriginalPolicyName = '';
        this.followUpPolicyId = '';
        this.dispatchEvent(new CustomEvent('pipelinedatareload', { bubbles: true, composed: true }));
    }

    handleFollowUpUpdated() {
        this.dispatchEvent(new CustomEvent('followupupdated'));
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
        // Suppress sort if a column resize just finished
        if (this._justFinishedResizing) return;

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

    get noticeReceivedDateHeaderClass() {
        return this.sortableColumns.has('noticeReceivedDate') ? 'header-cell notice-received-cell sortable' : 'header-cell notice-received-cell';
    }

    get statusHeaderClass() {
        return this.sortableColumns.has('cancellationDate') ? 'header-cell status-cell sortable' : 'header-cell status-cell';
    }

    get remarketStatusHeaderClass() {
        return this.sortableColumns.has('remarketStatus') ? 'header-cell remarket-status-cell sortable' : 'header-cell remarket-status-cell';
    }

    get premiumHeaderClass() {
        return this.sortableColumns.has('cancelledPremium') ? 'header-cell premium-cell sortable' : 'header-cell premium-cell';
    }

    get producerHeaderClass() {
        return this.sortableColumns.has('producer') ? 'header-cell producer-cell sortable' : 'header-cell producer-cell';
    }

    get followUpHeaderClass() {
        return this.sortableColumns.has('followUpDate') ? 'header-cell followup-cell sortable' : 'header-cell followup-cell';
    }

    get lostReasonHeaderClass() {
        return 'header-cell lost-reason-cell';
    }

    // Getters for sort icons visibility
    get showPolicyTypeSortIcon() {
        return this.sortableColumns.has('policyType');
    }

    get showPolicyNumberSortIcon() {
        return this.sortableColumns.has('policyNumber');
    }

    get showNoticeReceivedDateSortIcon() {
        return this.sortableColumns.has('noticeReceivedDate');
    }

    get showStatusSortIcon() {
        return this.sortableColumns.has('cancellationDate');
    }

    get showPremiumSortIcon() {
        return this.sortableColumns.has('cancelledPremium');
    }

    get showProducerSortIcon() {
        return this.sortableColumns.has('producer');
    }

    get showRemarketStatusSortIcon() {
        return this.sortableColumns.has('remarketStatus');
    }

    get showFollowUpSortIcon() {
        return this.sortableColumns.has('followUpDate');
    }

    // Sort direction getters for each column
    get policyTypeSortDirection() {
        return this.sortedBy === 'policyType' ? this.sortDirection : 'NONE';
    }

    get policyNumberSortDirection() {
        return this.sortedBy === 'policyNumber' ? this.sortDirection : 'NONE';
    }

    get noticeReceivedDateSortDirection() {
        return this.sortedBy === 'noticeReceivedDate' ? this.sortDirection : 'NONE';
    }

    get statusSortDirection() {
        return this.sortedBy === 'cancellationDate' ? this.sortDirection : 'NONE';
    }

    get remarketStatusSortDirection() {
        return this.sortedBy === 'remarketStatus' ? this.sortDirection : 'NONE';
    }

    get premiumSortDirection() {
        return this.sortedBy === 'cancelledPremium' ? this.sortDirection : 'NONE';
    }

    get producerSortDirection() {
        return this.sortedBy === 'producer' ? this.sortDirection : 'NONE';
    }

    get followUpSortDirection() {
        return this.sortedBy === 'followUpDate' ? this.sortDirection : 'NONE';
    }

    /**
     * @description Public API to reset sort state
     */
    @api
    resetSortState() {
        this.sortedBy = '';
        this.sortDirection = '';
    }
}

