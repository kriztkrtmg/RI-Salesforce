/**
 * @description Custom Quote Assist Table Component
 * @author Renegade
 * @group Quote Assist Pipeline
 */
import { LightningElement, api } from 'lwc';

// localStorage key for persisting column widths
const COLUMN_WIDTHS_STORAGE_KEY = 'ri_quoteAssistPipelineColumnWidths';

const DEFAULT_COLUMN_WIDTHS = {
    policyAccount: 190,
    department: 110,
    riskState: 88,
    status: 172,
    targetPremium: 120,
    supportType: 70,
    neededBy: 104,
    carriers: 140,
    requestorAssignee: 180,
    actions: 136,
};

const MIN_COLUMN_WIDTHS = {
    policyAccount: 178,
    department: 110,
    riskState: 88,
    status: 140,
    targetPremium: 130,
    supportType: 110,
    neededBy: 106,
    carriers: 140,
    requestorAssignee: 160,
    actions: 136,
};

export default class Ri_customQuoteAssistTable extends LightningElement {
    @api data = [];
    @api loading = false;
    @api totalRecords = 0;
    @api pageSize = 25;
    @api pageNumber = 1;
    @api isAdmin = false;

    selectedRows = new Set();
    selectAll = false;

    // Sorting state
    sortedBy = '';
    sortDirection = '';

    // Carriers tooltip state
    showCarriersTooltip = false;
    carriersTooltipItems = [];
    carriersTooltipStyle = '';

    // Column resize state
    columnWidths = { ...DEFAULT_COLUMN_WIDTHS };
    isResizing = false;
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
        policyAccount: 'Policy__r.VRNA__Policy_Type__c',
        targetPremium: 'Policy__r.VRNA__Target_Premium__c',
        neededBy: 'Turnaround_Date__c',
    };

    // Sortable columns configuration
    sortableColumns = new Set(['policyAccount', 'targetPremium', 'neededBy']);

    connectedCallback() {
        // Column resize setup
        this._boundHandleResizeMove = this.handleResizeMove.bind(this);
        this._boundHandleResizeEnd = this.handleResizeEnd.bind(this);
        this.loadColumnWidthsFromStorage();
    }

    renderedCallback() {
        this.setupResizeObserver();
    }

    disconnectedCallback() {
        // Column resize cleanup
        this.cleanupResizeListeners();
        this.teardownResizeObserver();
    }

    // ==========================================
    // Column Width Style Getters
    // ==========================================

    columnStyle(col) {
        return `width: ${this.columnWidths[col]}px; min-width: ${MIN_COLUMN_WIDTHS[col]}px; flex: none;`;
    }
    get policyAccountColumnStyle() {
        return this.columnStyle('policyAccount');
    }
    get departmentColumnStyle() {
        return this.columnStyle('department');
    }
    get riskStateColumnStyle() {
        return this.columnStyle('riskState');
    }
    get statusColumnStyle() {
        return this.columnStyle('status');
    }
    get targetPremiumColumnStyle() {
        return this.columnStyle('targetPremium');
    }
    get supportTypeColumnStyle() {
        return this.columnStyle('supportType');
    }
    get neededByColumnStyle() {
        return this.columnStyle('neededBy');
    }
    get carriersColumnStyle() {
        return this.columnStyle('carriers');
    }
    get requestorAssigneeColumnStyle() {
        return this.columnStyle('requestorAssignee');
    }
    get actionsColumnStyle() {
        return this.columnStyle('actions');
    }
    get tableContainerClass() {
        return this.isResizing
            ? 'custom-table-container resizing'
            : 'custom-table-container';
    }
    get tableContentStyle() {
        const totalWidth = Object.values(this.columnWidths).reduce(
            (sum, width) => sum + width,
            0
        );
        return `min-width: ${totalWidth}px; width: 100%;`;
    }

    // ==========================================
    // Auto-Fit / Responsive Column Sizing
    // ==========================================

    setupResizeObserver() {
        const scrollContainer = this.template.querySelector(
            '.table-scroll-container'
        );
        if (!scrollContainer) {
            this.teardownResizeObserver();
            return;
        }
        if (this._resizeObserver) return;
        this._resizeObserver = new ResizeObserver((entries) => {
            for (const entry of entries) {
                const newWidth = entry.contentRect.width;
                if (
                    newWidth > 0 &&
                    Math.abs(newWidth - this._containerWidth) > 1
                ) {
                    this._containerWidth = newWidth;
                    if (!this._hasPersistedWidths) {
                        this.fitColumnsToContainer();
                    } else {
                        const totalColumnWidth = Object.values(
                            this.columnWidths
                        ).reduce((sum, w) => sum + w, 0);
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
        const totalColumnWidth = columns.reduce(
            (sum, col) => sum + this.columnWidths[col],
            0
        );
        if (totalColumnWidth <= 0) return;
        if (Math.abs(this._containerWidth - totalColumnWidth) <= 2) return;
        const scaleFactor = this._containerWidth / totalColumnWidth;
        const newWidths = {};
        let totalNewWidth = 0;
        columns.forEach((col) => {
            const scaled = Math.round(this.columnWidths[col] * scaleFactor);
            const minWidth = MIN_COLUMN_WIDTHS[col] || 100;
            newWidths[col] = Math.max(minWidth, scaled);
            totalNewWidth += newWidths[col];
        });
        const remainder = Math.round(this._containerWidth - totalNewWidth);
        if (remainder !== 0) {
            const adjustableCol = columns.reduce((best, col) => {
                const room = newWidths[col] - (MIN_COLUMN_WIDTHS[col] || 100);
                const bestRoom =
                    newWidths[best] - (MIN_COLUMN_WIDTHS[best] || 100);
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
        this._startX =
            event.clientX || (event.touches && event.touches[0]?.clientX) || 0;
        this._startWidth = this.columnWidths[column];
        document.addEventListener('mousemove', this._boundHandleResizeMove);
        document.addEventListener('mouseup', this._boundHandleResizeEnd);
        document.addEventListener('touchmove', this._boundHandleResizeMove, {
            passive: false,
        });
        document.addEventListener('touchend', this._boundHandleResizeEnd);
    }

    handleResizeMove(event) {
        if (!this.isResizing || !this._currentResizeColumn) return;
        event.preventDefault();
        const currentX =
            event.clientX || (event.touches && event.touches[0]?.clientX) || 0;
        const diff = currentX - this._startX;
        const minWidth = MIN_COLUMN_WIDTHS[this._currentResizeColumn] || 100;
        const newWidth = Math.max(minWidth, this._startWidth + diff);
        this.columnWidths = {
            ...this.columnWidths,
            [this._currentResizeColumn]: newWidth,
        };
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
        setTimeout(() => {
            this._justFinishedResizing = false;
        }, 0);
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
            localStorage.setItem(
                COLUMN_WIDTHS_STORAGE_KEY,
                JSON.stringify(this.columnWidths)
            );
            this._hasPersistedWidths = true;
        } catch (e) {
            /* noop */
        }
    }

    loadColumnWidthsFromStorage() {
        try {
            const saved = localStorage.getItem(COLUMN_WIDTHS_STORAGE_KEY);
            if (saved) {
                this.columnWidths = {
                    ...DEFAULT_COLUMN_WIDTHS,
                    ...JSON.parse(saved),
                };
                this._hasPersistedWidths = true;
            }
        } catch (e) {
            this.columnWidths = { ...DEFAULT_COLUMN_WIDTHS };
        }
    }

    @api
    resetColumnWidths() {
        this.columnWidths = { ...DEFAULT_COLUMN_WIDTHS };
        this._hasPersistedWidths = false;
        this.saveColumnWidthsToStorage();
        this.fitColumnsToContainer();
    }

    // ==========================================
    // Data Getters
    // ==========================================

    get hasRecords() {
        return this.data && this.data.length > 0;
    }

    get formattedRecords() {
        if (!this.data || this.data.length === 0) {
            return [];
        }

        return this.data.map((record) => {
            const status = record.displayPolicyStatus || '';
            const carriers = record.displayCarriersRequested || '';
            const carriersParsed = this.parseCarriers(carriers);
            const isClaimable = record.isClaimable || false;

            const assignee = record.displayAssignee || 'Unassigned';
            const isUnassigned =
                !record.displayAssignee ||
                record.displayAssignee === 'Unassigned';
            const requestor = record.displayRequestor || '';
            const isRequestorEmpty = !requestor;

            return {
                ...record,
                displayStatus: status,
                displayCarriersTruncated: carriersParsed.truncated,
                displayCarriersFull: carriersParsed.full,
                carriersOverflowText: carriersParsed.overflow,
                carriersList: carriersParsed.carriersList,
                hasMultipleCarriers: carriersParsed.hasMultiple,
                displayRequestorText: isRequestorEmpty
                    ? 'Unassigned'
                    : requestor,
                requestorClass: isRequestorEmpty
                    ? 'cell-text-bold unassigned-text'
                    : 'cell-text-bold',
                displayAssigneeText: assignee,
                assigneeClass: isUnassigned
                    ? 'cell-text-secondary unassigned-text'
                    : 'cell-text-secondary',
                statusClass: this.getStatusClass(status),
                isClaimable: isClaimable,
                isSelected: this.selectedRows.has(record.Id),
                showSupportTypeLink: this.isAdmin && record.quoteAssistId,
                quoteAssistRecordUrl: record.quoteAssistId
                    ? `/${record.quoteAssistId}`
                    : '',
            };
        });
    }

    /**
     * @description Parses a comma-separated carriers string and returns truncated display with overflow count
     * @param {string} carriersString - Comma-separated list of carrier names
     * @returns {Object} { truncated, full, overflow }
     */
    parseCarriers(carriersString) {
        if (!carriersString) {
            return {
                truncated: '',
                full: '',
                overflow: '',
                carriersList: [],
                hasMultiple: false,
            };
        }

        const carriers = carriersString
            .split(';')
            .map((c) => c.trim())
            .filter((c) => c);
        if (carriers.length === 0) {
            return {
                truncated: '',
                full: '',
                overflow: '',
                carriersList: [],
                hasMultiple: false,
            };
        }

        const full = carriers.join('; ');

        if (carriers.length === 1) {
            return {
                truncated: carriers[0],
                full,
                overflow: '',
                carriersList: carriers,
                hasMultiple: false,
            };
        }

        const remaining = carriers.length - 1;
        return {
            truncated: carriers[0],
            full,
            overflow: `+${remaining}`,
            carriersList: carriers,
            hasMultiple: true,
        };
    }

    getStatusClass() {
        return 'status-badge';
    }

    handleCarrierTooltipShow(event) {
        const wrapper = event.currentTarget;
        const carriersStr = wrapper.dataset.carriers || '';
        const items = carriersStr.split('; ').filter((c) => c);
        if (items.length === 0) return;

        this.carriersTooltipItems = items;

        const rect = wrapper.getBoundingClientRect();
        const tooltipTop = rect.bottom + 8;
        const tooltipLeft = rect.left + rect.width / 2;

        this.carriersTooltipStyle = `position: fixed; top: ${tooltipTop}px; left: ${tooltipLeft}px; transform: translateX(-50%); z-index: 10000;`;
        this.showCarriersTooltip = true;
    }

    handleCarrierTooltipHide() {
        this.showCarriersTooltip = false;
    }

    // ==========================================
    // Pagination
    // ==========================================

    get totalPages() {
        return Math.ceil(this.totalRecords / this.pageSize) || 1;
    }

    get disablePrevious() {
        return this.pageNumber <= 1;
    }

    get disableNext() {
        return this.pageNumber >= this.totalPages;
    }

    get startRecord() {
        if (this.totalRecords === 0) return 0;
        return (this.pageNumber - 1) * this.pageSize + 1;
    }

    get endRecord() {
        const end = this.pageNumber * this.pageSize;
        return end > this.totalRecords ? this.totalRecords : end;
    }

    // ==========================================
    // Selection Handlers
    // ==========================================

    handleSelectAll(event) {
        this.selectAll = event.target.checked;

        if (this.selectAll) {
            this.selectedRows = new Set(this.data.map((record) => record.Id));
        } else {
            this.selectedRows = new Set();
        }

        this.dispatchSelectionEvent();
    }

    handleRowSelect(event) {
        const recordId = event.currentTarget.dataset.id;
        const updated = new Set(this.selectedRows);

        if (event.target.checked) {
            updated.add(recordId);
        } else {
            updated.delete(recordId);
            this.selectAll = false;
        }

        this.selectedRows = updated;
        this.dispatchSelectionEvent();
    }

    dispatchSelectionEvent() {
        const selectedRecords = this.data.filter((r) =>
            this.selectedRows.has(r.Id)
        );
        this.dispatchEvent(
            new CustomEvent('rowselection', {
                detail: {
                    selectedRows: selectedRecords,
                    selectedIds: Array.from(this.selectedRows),
                },
            })
        );
    }

    // ==========================================
    // Action Handlers
    // ==========================================

    handleClaim(event) {
        const quoteAssistId = event.currentTarget.dataset.id;
        this.dispatchEvent(
            new CustomEvent('claim', {
                detail: { quoteAssistId },
            })
        );
    }

    handleActions(event) {
        const quoteAssistId = event.currentTarget.dataset.id;
        this.dispatchEvent(
            new CustomEvent('actions', {
                detail: { quoteAssistId },
            })
        );
    }

    // ==========================================
    // Pagination Handlers
    // ==========================================

    handleTogglePageSizeMenu() {
        // TODO: Implement page size dropdown menu
    }

    handlePreviousPage() {
        if (this.pageNumber > 1) {
            this.dispatchEvent(
                new CustomEvent('pagechange', {
                    detail: { pageNumber: this.pageNumber - 1 },
                })
            );
        }
    }

    handleNextPage() {
        if (this.pageNumber < this.totalPages) {
            this.dispatchEvent(
                new CustomEvent('pagechange', {
                    detail: { pageNumber: this.pageNumber + 1 },
                })
            );
        }
    }

    // ==========================================
    // Sort Handlers
    // ==========================================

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

        // Dispatch sort event to parent
        this.dispatchEvent(
            new CustomEvent('sort', {
                detail: {
                    sortBy: dbField,
                    sortDirection: this.sortDirection,
                },
            })
        );
    }

    // ==========================================
    // Header Class Getters
    // ==========================================

    get policyAccountHeaderClass() {
        return this.sortableColumns.has('policyAccount')
            ? 'header-cell policy-account-cell sortable'
            : 'header-cell policy-account-cell';
    }

    get targetPremiumHeaderClass() {
        return this.sortableColumns.has('targetPremium')
            ? 'header-cell premium-cell sortable'
            : 'header-cell premium-cell';
    }

    get neededByHeaderClass() {
        return this.sortableColumns.has('neededBy')
            ? 'header-cell needed-by-cell sortable'
            : 'header-cell needed-by-cell';
    }

    // ==========================================
    // Sort Icon Visibility Getters
    // ==========================================

    get showPolicyAccountSortIcon() {
        return this.sortableColumns.has('policyAccount');
    }

    get showTargetPremiumSortIcon() {
        return this.sortableColumns.has('targetPremium');
    }

    get showNeededBySortIcon() {
        return this.sortableColumns.has('neededBy');
    }

    // ==========================================
    // Sort Direction Getters
    // ==========================================

    get policyAccountSortDirection() {
        return this.sortedBy === 'policyAccount' ? this.sortDirection : 'NONE';
    }

    get targetPremiumSortDirection() {
        return this.sortedBy === 'targetPremium' ? this.sortDirection : 'NONE';
    }

    get neededBySortDirection() {
        return this.sortedBy === 'neededBy' ? this.sortDirection : 'NONE';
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
