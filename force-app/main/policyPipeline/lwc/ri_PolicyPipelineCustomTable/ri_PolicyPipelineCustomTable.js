/**
 * @description Custom Policy Table Component for Prospect Pipeline
 * @author Renegade
 * @group Policy Pipeline
 */
import { LightningElement, api, track } from 'lwc';
import { tagColors, statusColors, formatPolicyLabel } from 'c/ri_PolicyPipelineUtils';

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
