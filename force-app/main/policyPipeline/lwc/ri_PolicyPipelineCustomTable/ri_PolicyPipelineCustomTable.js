/**
 * @description Custom Policy Table Component for Prospect Pipeline
 * @author Renegade
 * @group Policy Pipeline
 */
import { LightningElement, api, track } from 'lwc';
import { tagColors, statusColors, formatPolicyLabel } from 'c/ri_PolicyPipelineUtils';

// localStorage key for persisting column widths
const COLUMN_WIDTHS_STORAGE_KEY = 'ri_policyPipelineColumnWidths';

// Default column widths in pixels
const DEFAULT_COLUMN_WIDTHS = {
    policyName: 250,
    status: 150,
    addedDate: 180,
    targetPremium: 140,
    effectiveDate: 130,
    producer: 180,
    actions: 150
};

// Minimum column widths to prevent columns from becoming too narrow
const MIN_COLUMN_WIDTHS = {
    policyName: 180,
    status: 140,
    addedDate: 160,
    targetPremium: 140,
    effectiveDate: 130,
    producer: 140,
    actions: 100
};

export default class Ri_PolicyPipelineCustomTable extends LightningElement {
    @api policies = [];
    @api loading = false;
    @api totalCount = 0;
    @api pageSize = 25;
    @api pageNumber = 1;

    @track selectedRows = new Set();
    @track selectAll = false;

    @track policyIdForDrawer = null;
    @track showPolicyDrawer = false;

    // Sorting state
    @track sortedBy = '';
    @track sortDirection = 'DESC';

    // Column resize state
    @track columnWidths = { ...DEFAULT_COLUMN_WIDTHS };
    @track isResizing = false;
    _currentResizeColumn = null;
    _startX = 0;
    _startWidth = 0;
    _boundHandleResizeMove = null;
    _boundHandleResizeEnd = null;

    // Auto-fit / responsive state
    _resizeObserver = null;
    _containerWidth = 0;
    _justFinishedResizing = false;
    _hasPersistedWidths = false;

    // Field mapping from UI column names to database field names
    fieldMapping = {
        'policyName': 'VRNA__Policy_Type__c',
        'accountName': 'VRNA__Account__r.Name',
        'status': 'VRNA__Status__c',
        'addedDate': 'CreatedDate',
        'source': 'ReferralSource',
        'targetPremium': 'VRNA__Target_Premium__c',
        'effectiveDate': 'VRNA__Effective_Date__c',
        'producer': 'VRNA__Primary_Producer__r.Name',
        'accountManager': 'VRNA__Account_Manager__r.Name'
    };

    // Sortable columns configuration
    sortableColumns = new Set([
        'policyName',
        'addedDate',
        'targetPremium',
        'effectiveDate',
        'producer'
    ]);

    // ==========================================
    // Lifecycle Hooks
    // ==========================================
    
    connectedCallback() {
        this._boundHandleResizeMove = this.handleResizeMove.bind(this);
        this._boundHandleResizeEnd = this.handleResizeEnd.bind(this);
        this.loadColumnWidthsFromStorage();
    }

    renderedCallback() {
        this.setupResizeObserver();
    }

    disconnectedCallback() {
        this.cleanupResizeListeners();
        this.teardownResizeObserver();
    }

    // ==========================================
    // Column Width Style Getters
    // ==========================================

    get policyNameColumnStyle() {
        return `width: ${this.columnWidths.policyName}px; min-width: ${MIN_COLUMN_WIDTHS.policyName}px; flex: none;`;
    }

    get statusColumnStyle() {
        return `width: ${this.columnWidths.status}px; min-width: ${MIN_COLUMN_WIDTHS.status}px; flex: none;`;
    }

    get addedDateColumnStyle() {
        return `width: ${this.columnWidths.addedDate}px; min-width: ${MIN_COLUMN_WIDTHS.addedDate}px; flex: none;`;
    }

    get targetPremiumColumnStyle() {
        return `width: ${this.columnWidths.targetPremium}px; min-width: ${MIN_COLUMN_WIDTHS.targetPremium}px; flex: none;`;
    }

    get effectiveDateColumnStyle() {
        return `width: ${this.columnWidths.effectiveDate}px; min-width: ${MIN_COLUMN_WIDTHS.effectiveDate}px; flex: none;`;
    }

    get producerColumnStyle() {
        return `width: ${this.columnWidths.producer}px; min-width: ${MIN_COLUMN_WIDTHS.producer}px; flex: none;`;
    }

    get actionsColumnStyle() {
        return `width: ${this.columnWidths.actions}px; min-width: ${MIN_COLUMN_WIDTHS.actions}px; flex: none;`;
    }

    get tableContainerClass() {
        return this.isResizing ? 'custom-table-container resizing' : 'custom-table-container';
    }

    /**
     * @description Calculate table content width.
     *              Uses the larger of total column widths or 100% so the table always
     *              fills the container, but allows horizontal scroll when columns exceed it.
     * @returns {string} CSS min-width style for the table content
     */
    get tableContentStyle() {
        const totalWidth = Object.values(this.columnWidths).reduce((sum, width) => sum + width, 0);
        return `min-width: ${totalWidth}px; width: 100%;`;
    }

    // ==========================================
    // Auto-Fit / Responsive Column Sizing
    // ==========================================

    /**
     * @description Set up a ResizeObserver on the scroll container to detect
     *              width changes (initial load, filter panel collapse/expand, window resize).
     *              Called from renderedCallback since the DOM element may not exist on first render.
     */
    setupResizeObserver() {
        const scrollContainer = this.template.querySelector('.table-scroll-container');

        if (!scrollContainer) {
            // Container not in DOM yet (loading or no data) - tear down any stale observer
            this.teardownResizeObserver();
            return;
        }

        // Already observing this element
        if (this._resizeObserver) return;

        this._resizeObserver = new ResizeObserver((entries) => {
            for (const entry of entries) {
                const newWidth = entry.contentRect.width;
                // Only react to meaningful width changes (ignore sub-pixel jitter)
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

    /**
     * @description Disconnect and clean up the ResizeObserver
     */
    teardownResizeObserver() {
        if (this._resizeObserver) {
            this._resizeObserver.disconnect();
            this._resizeObserver = null;
        }
    }

    /**
     * @description Proportionally scale all column widths to exactly fill the available
     *              container width. Respects minimum column widths. Skipped during active
     *              manual resize to avoid fighting with the user's drag.
     */
    fitColumnsToContainer() {
        if (this._containerWidth <= 0 || this.isResizing) return;

        const columns = Object.keys(this.columnWidths);
        const totalColumnWidth = columns.reduce((sum, col) => sum + this.columnWidths[col], 0);

        if (totalColumnWidth <= 0) return;

        const availableWidth = this._containerWidth;

        // Skip if already matching (within 2px tolerance for sub-pixel rounding)
        if (Math.abs(availableWidth - totalColumnWidth) <= 2) return;

        const scaleFactor = availableWidth / totalColumnWidth;
        const newWidths = {};
        let totalNewWidth = 0;

        // First pass: scale each column proportionally, clamping to its minimum
        columns.forEach(col => {
            const scaled = Math.round(this.columnWidths[col] * scaleFactor);
            const minWidth = MIN_COLUMN_WIDTHS[col] || 100;
            newWidths[col] = Math.max(minWidth, scaled);
            totalNewWidth += newWidths[col];
        });

        // Second pass: distribute any remaining pixels (from rounding / min-width clamping)
        // to the column with the most room above its minimum
        const remainder = Math.round(availableWidth - totalNewWidth);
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

    /**
     * @description Start column resize operation
     * @param {Event} event - Mouse or touch event from resize handle
     */
    handleResizeStart(event) {
        event.preventDefault();
        event.stopPropagation();
        
        const column = event.currentTarget.dataset.column;
        if (!column) return;

        this.isResizing = true;
        this._currentResizeColumn = column;
        this._startX = event.clientX || (event.touches && event.touches[0]?.clientX) || 0;
        this._startWidth = this.columnWidths[column];

        // Add document-level listeners for move and end events
        document.addEventListener('mousemove', this._boundHandleResizeMove);
        document.addEventListener('mouseup', this._boundHandleResizeEnd);
        document.addEventListener('touchmove', this._boundHandleResizeMove, { passive: false });
        document.addEventListener('touchend', this._boundHandleResizeEnd);
    }

    /**
     * @description Handle column resize drag movement
     * @param {Event} event - Mouse or touch move event
     */
    handleResizeMove(event) {
        if (!this.isResizing || !this._currentResizeColumn) return;

        event.preventDefault();
        
        const currentX = event.clientX || (event.touches && event.touches[0]?.clientX) || 0;
        const diff = currentX - this._startX;
        const minWidth = MIN_COLUMN_WIDTHS[this._currentResizeColumn] || 100;
        const newWidth = Math.max(minWidth, this._startWidth + diff);

        // Update column width reactively
        this.columnWidths = {
            ...this.columnWidths,
            [this._currentResizeColumn]: newWidth
        };
    }

    /**
     * @description End column resize operation and persist to localStorage
     */
    handleResizeEnd() {
        if (!this.isResizing) return;

        this.cleanupResizeListeners();
        this.isResizing = false;
        this._currentResizeColumn = null;
        this._startX = 0;
        this._startWidth = 0;

        // Suppress the click event that fires after mouseup on the header cell
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._justFinishedResizing = true;
        setTimeout(() => {
            this._justFinishedResizing = false;
        }, 0);

        // Persist column widths to localStorage
        this.saveColumnWidthsToStorage();
    }

    /**
     * @description Clean up document-level event listeners
     */
    cleanupResizeListeners() {
        document.removeEventListener('mousemove', this._boundHandleResizeMove);
        document.removeEventListener('mouseup', this._boundHandleResizeEnd);
        document.removeEventListener('touchmove', this._boundHandleResizeMove);
        document.removeEventListener('touchend', this._boundHandleResizeEnd);
    }

    // ==========================================
    // localStorage Persistence
    // ==========================================

    /**
     * @description Save column widths to localStorage
     */
    saveColumnWidthsToStorage() {
        try {
            localStorage.setItem(COLUMN_WIDTHS_STORAGE_KEY, JSON.stringify(this.columnWidths));
            this._hasPersistedWidths = true;
        } catch (e) {
            // localStorage may not be available in some contexts
        }
    }

    /**
     * @description Load column widths from localStorage
     */
    loadColumnWidthsFromStorage() {
        try {
            const savedWidths = localStorage.getItem(COLUMN_WIDTHS_STORAGE_KEY);
            if (savedWidths) {
                const parsed = JSON.parse(savedWidths);
                // Merge saved widths with defaults to handle any new columns
                this.columnWidths = { ...DEFAULT_COLUMN_WIDTHS, ...parsed };
                this._hasPersistedWidths = true;
            }
        } catch (e) {
            // Use default widths if localStorage is unavailable or corrupted
            this.columnWidths = { ...DEFAULT_COLUMN_WIDTHS };
        }
    }

    /**
     * @description Public API to reset column widths to defaults and re-fit to container
     */
    @api
    resetColumnWidths() {
        this.columnWidths = { ...DEFAULT_COLUMN_WIDTHS };
        this._hasPersistedWidths = false;
        this.saveColumnWidthsToStorage();
        // Re-fit to current container since ResizeObserver won't fire (container size unchanged)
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
            const tag = policy.tag || '';
            const status = policy.VRNA__Status__c || '';
            const statusColor = statusColors[status] || { bg: '#d3d3d3', text: '#666666' };
            
            // Format dates - CreatedDate needs formatting since it's DateTime
            const addedDate = policy.CreatedDate 
                ? this.formatDateOnly(new Date(policy.CreatedDate))
                : '';
            const effectiveDate = policy.VRNA__Effective_Date__c || '';
            const expirationDate = policy.VRNA__Expiration_Date__c || '';
            
            // Get producer and account manager names
            const primaryProducer = policy.VRNA__Primary_Producer__r?.Name || 
                                   policy.primaryProducer || 
                                   '';
            const accountManager = policy.VRNA__Account_Manager__r?.Name || 
                                 policy.accountManager || 
                                 '';
            
            // Generate links for producer and account manager
            const producerLink = policy.VRNA__Primary_Producer__c ? `/lightning/r/User/${policy.VRNA__Primary_Producer__c}/view` : '';
            const accountManagerLink = policy.VRNA__Account_Manager__c ? `/lightning/r/User/${policy.VRNA__Account_Manager__c}/view` : '';
            
            // Get next best actions
            const nextActions = this.getNextBestActions(status);
            const mainAction = nextActions[0] || { label: 'Actions', eventName: 'action' };
            const dropDownActions = nextActions.slice(1);
            
            // Display "Recently Sold" for "New" status, otherwise use the status as-is
            // const displayStatus = status === 'New' ? 'Recently Sold' : status;
            const displayStatus = status;
            // Format days in stage text
            const daysInStage = policy.daysInStage;
            let daysText = '';
            let hasDaysInStage = false;
            if (displayStatus !== 'New') {
                if (daysInStage !== null && daysInStage !== undefined) {
                    hasDaysInStage = true;
                    if (daysInStage === 0) {
                        const createdDiff = this.calculateDaysBetween(policy.CreatedDate, new Date());
                        if (createdDiff === null || createdDiff === undefined || createdDiff === 0) {
                            daysText = 'Today';
                        } else if (createdDiff === 1) {
                            daysText = 'Since 1 day';
                        } else {
                            daysText = `Since ${createdDiff} days`;
                        }
                    } else if (daysInStage === 1) {
                        daysText = 'Since 1 day';
                    } else {
                        daysText = `Since ${daysInStage} days`;
                    }
                } else {
                    hasDaysInStage = true; // Set to true so the UI displays the fallback text
                    const createdDiff = this.calculateDaysBetween(policy.CreatedDate, new Date());
                    if (createdDiff === null || createdDiff === undefined || createdDiff === 0 || createdDiff < 0) {
                        daysText = 'Today';
                    } else if (createdDiff === 1) {
                        daysText = 'Since 1 day';
                    } else {
                        daysText = `Since ${createdDiff} days`;
                    }
                }
            }
            return {
                ...policy,
                displayStatus: displayStatus,
                statusStyle: `background-color: ${statusColor.bg}; color: ${statusColor.text}; padding: 4px 16px; border-radius: 28px; font-weight: 600; font-size: 12px; white-space: nowrap; height: 20px; display: flex; align-items: center; justify-content: center;`,
                displayAccountName: policy.accountName || '',
                accountLink: policy.accountLink || '',
                displayPolicyName: formatPolicyLabel(policy.VRNA__Policy_Type__c, policy.VRNA__Expiration_Date__c) || policy.Name || '',
                policyLink: policy.policyLink || '',
                displayAddedDate: addedDate,
                displayEffectiveDate: effectiveDate,
                displayExpirationDate: expirationDate,
                formattedPremium: this.formatCurrency(policy.VRNA__Target_Premium__c),
                displaySource: policy.ReferralSource || '',
                displayPrimaryProducer: primaryProducer,
                displayAccountManager: accountManager,
                producerLink: producerLink,
                accountManagerLink: accountManagerLink,
                displayActionLabel: mainAction.label,
                actionEventName: mainAction.eventName,
                hasDropDownActions: dropDownActions.length > 0,
                dropDownActions: dropDownActions,
                selected: this.selectedRows.has(policy.Id),
                hasDaysInStage: hasDaysInStage,
                daysText: daysText
            };
        });
    }

    calculateDaysBetween(date1, date2) {
        const MS_PER_DAY = 1000 * 60 * 60 * 24;

        if (!date1 || !date2) return null;
        const d1 = this.toMidnight(new Date(date1));
        const d2 = this.toMidnight(new Date(date2));
        return Math.floor((d2 - d1) / MS_PER_DAY);
    }

    toMidnight(date) {
        date.setHours(0, 0, 0, 0);
        return date;
    }

    getNextBestActions(status) {
        const actionMap = {
            'Pre-Qualification': [
                { label: 'Explore Markets', eventName: 'exploremarkets' },
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Create Proposal', eventName: 'addquote' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Quoting': [
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Create Proposal', eventName: 'addquote' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Submission to Carrier(s)': [
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Create Proposal', eventName: 'addquote' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Proposal': [
                { label: 'Quote Assist', eventName: 'quoteassist' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ],
            'Pending': [
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Send Portal Link', eventName: 'sendportallink' },
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ]
        };
        
        return actionMap[status] || [{ label: 'Send Portal Link', eventName: 'sendportallink' }];
    }

    formatCurrency(value) {
        if (value == null || value == undefined) return '';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 2,
            maximumFractionDigits: 2
        }).format(value);
    }

    formatDateOnly(date) {
        if (!date) return '';
        const month = date.toLocaleDateString('en-US', { month: 'short' });
        const day = date.getDate();
        const year = date.getFullYear();
        return `${month} ${day}, ${year}`;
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
            detail: { 
                selectedRows: selectedPolicies, 
                selectedIds: Array.from(this.selectedRows),
                dispatchedRows: selectedPolicies.map(p => ({
                    Id: p.Id,
                    Name: p.Name,
                    tag: p.tag,
                    VRNA__Expiration_Date__c: p.VRNA__Expiration_Date__c
                }))
            }
        }));
    }

    handleActions(event) {
        const policyId = event.currentTarget.dataset.id;
        const policy = this.formattedPolicies.find(p => p.Id === policyId);
        if (policy) {
            this.dispatchEvent(new CustomEvent('actionclick', {
                detail: { 
                    policyId: policyId,
                    eventName: policy.actionEventName
                }
            }));
        }
    }

    handleViewPolicy(event) {
        const policyId = event.currentTarget.dataset.id;
        this.policyIdForDrawer = policyId;
        this.showPolicyDrawer = true;
    }

    handleCloseDrawer() {
        this.showPolicyDrawer = false;
        this.policyIdForDrawer = null;
    }

    handleMenuSelect(event) {
        const policyId = event.currentTarget.dataset.id;
        const selectedLabel = event.detail.value;
        const policy = this.formattedPolicies.find(p => p.Id === policyId);
        
        if (policy && policy.dropDownActions) {
            const selectedAction = policy.dropDownActions.find(action => action.label === selectedLabel);
            if (selectedAction) {
                this.dispatchEvent(new CustomEvent('actionclick', {
                    detail: { 
                        policyId: policyId,
                        eventName: selectedAction.eventName
                    }
                }));
            }
        }
    }

    handleActivityClick(event) {
        const policyId = event.detail.rowId;
        this.dispatchEvent(new CustomEvent('actionclick', {
            detail: { 
                policyId: policyId,
                eventName: 'communication'
            }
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

    @api
    clearSelection() {
        this.selectedRows = new Set();
        this.selectAll = false;
        this.dispatchSelectionEvent();
    }

    @api
    resetSelection() {
        this.clearSelection();
    }

    /**
     * @description Handle column header click for sorting
     * @param {Event} event - Click event from column header
     */
    handleSort(event) {
        // Ignore clicks that originate from a resize operation
        if (this._justFinishedResizing) {
            return;
        }

        const column = event.currentTarget.dataset.column;
        
        // Only handle sortable columns
        if (!this.sortableColumns.has(column)) {
            return;
        }

        // Toggle direction if same column, otherwise default to DESC for this pipeline
        if (this.sortedBy === column) {
            this.sortDirection = this.sortDirection === 'ASC' ? 'DESC' : 'ASC';
        } else {
            this.sortedBy = column;
            this.sortDirection = 'DESC';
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
    get policyNameHeaderClass() {
        return this.sortableColumns.has('policyName') ? 'header-cell checkbox-cell sortable' : 'header-cell checkbox-cell';
    }

    get statusHeaderClass() {
        return this.sortableColumns.has('status') ? 'header-cell status-cell sortable' : 'header-cell status-cell';
    }

    get addedDateHeaderClass() {
        return this.sortableColumns.has('addedDate') ? 'header-cell added-date-source-cell sortable' : 'header-cell added-date-source-cell';
    }

    get premiumHeaderClass() {
        return this.sortableColumns.has('targetPremium') ? 'header-cell premium-cell sortable' : 'header-cell premium-cell';
    }

    get effectiveDateHeaderClass() {
        return this.sortableColumns.has('effectiveDate') ? 'header-cell effective-date-cell sortable' : 'header-cell effective-date-cell';
    }

    get producerHeaderClass() {
        return this.sortableColumns.has('producer') ? 'header-cell producer-cell sortable' : 'header-cell producer-cell';
    }

    // Getters for sort icons visibility
    get showPolicyNameSortIcon() {
        return this.sortableColumns.has('policyName');
    }

    get showStatusSortIcon() {
        return this.sortableColumns.has('status');
    }

    get showAddedDateSortIcon() {
        return this.sortableColumns.has('addedDate');
    }

    get showPremiumSortIcon() {
        return this.sortableColumns.has('targetPremium');
    }

    get showEffectiveDateSortIcon() {
        return this.sortableColumns.has('effectiveDate');
    }

    get showProducerSortIcon() {
        return this.sortableColumns.has('producer');
    }

    // Sort direction getters for each column
    get policyNameSortDirection() {
        return this.sortedBy === 'policyName' ? this.sortDirection : 'NONE';
    }

    get statusSortDirection() {
        return this.sortedBy === 'status' ? this.sortDirection : 'NONE';
    }

    get addedDateSortDirection() {
        return this.sortedBy === 'addedDate' ? this.sortDirection : 'NONE';
    }

    get premiumSortDirection() {
        return this.sortedBy === 'targetPremium' ? this.sortDirection : 'NONE';
    }

    get effectiveDateSortDirection() {
        return this.sortedBy === 'effectiveDate' ? this.sortDirection : 'NONE';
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
        this.sortDirection = 'DESC';
    }
}
