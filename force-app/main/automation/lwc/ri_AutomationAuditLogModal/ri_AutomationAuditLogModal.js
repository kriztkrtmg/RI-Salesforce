import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAuditLog from '@salesforce/apex/RI_AutomationAuditLogController.getAuditLog';
import getAuditLogUsers from '@salesforce/apex/RI_AutomationAuditLogController.getAuditLogUsers';

const ACTION_BADGE_CLASS = {
    Created: 'audit-badge audit-badge--created',
    'Step Added': 'audit-badge audit-badge--added',
    Activated: 'audit-badge audit-badge--activated',
    Deactivated: 'audit-badge audit-badge--deactivated',
    Updated: 'audit-badge audit-badge--updated'
};

export default class Ri_AutomationAuditLogModal extends LightningElement {
    _showModal = false;

    @api automationName = '';

    @track isLoading = false;
    @track entries = [];
    @track truncated = false;
    @track userOptions = [{ label: 'All users', value: '' }];
    @track selectedUserId = '';
    @track startDate = '';
    @track endDate = '';

    _automationId = null;

    @api
    get showModal() {
        return this._showModal;
    }
    set showModal(value) {
        const next = Boolean(value);
        const wasOpen = this._showModal;
        this._showModal = next;
        if (next && !wasOpen && this._automationId) {
            this.loadUsers();
            this.loadEntries();
        }
    }

    @api
    get automationId() {
        return this._automationId;
    }
    set automationId(value) {
        this._automationId = value || null;
        if (this._showModal && this._automationId) {
            this.loadUsers();
            this.loadEntries();
        }
    }

    get modalTitle() {
        const name = this.automationName && this.automationName.trim() ? this.automationName : 'Automation';
        return `${name} — Audit Log`;
    }

    get hasEntries() {
        return Array.isArray(this.entries) && this.entries.length > 0;
    }

    get exportDisabled() {
        return this.isLoading || !this.hasEntries;
    }

    get decoratedEntries() {
        return (this.entries || []).map((entry, index) => ({
            ...entry,
            key: entry.id || `row-${index}`,
            badgeClass: ACTION_BADGE_CLASS[entry.actionType] || 'audit-badge audit-badge--updated',
            userDisplay: entry.userName && entry.userName.trim() ? entry.userName : '—',
            summaryDisplay: entry.summary || ''
        }));
    }

    async loadUsers() {
        if (!this._automationId) {
            return;
        }
        try {
            const users = await getAuditLogUsers({ automationId: this._automationId });
            const base = [{ label: 'All users', value: '' }];
            (users || []).forEach(u => {
                base.push({ label: u.name, value: u.id });
            });
            this.userOptions = base;
        } catch (error) {
            // Silent — the filter just stays with "All users".
            // eslint-disable-next-line no-console
            console.error('Error loading audit-log users', error);
        }
    }

    async loadEntries() {
        if (!this._automationId) {
            this.entries = [];
            this.truncated = false;
            return;
        }

        this.isLoading = true;
        try {
            const result = await getAuditLog({
                automationId: this._automationId,
                startDate: this.toDatetimeStart(this.startDate),
                endDate: this.toDatetimeEnd(this.endDate),
                userId: this.selectedUserId || null,
                maxRecords: 500
            });
            this.entries = Array.isArray(result?.entries) ? result.entries : [];
            this.truncated = Boolean(result?.truncated);
        } catch (error) {
            this.entries = [];
            this.truncated = false;
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error?.body?.message || error?.message || 'Failed to load audit log',
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
        }
    }

    handleUserChange(event) {
        this.selectedUserId = event.detail.value || '';
        this.loadEntries();
    }

    handleStartDateChange(event) {
        this.startDate = event.target.value || '';
        this.loadEntries();
    }

    handleEndDateChange(event) {
        this.endDate = event.target.value || '';
        this.loadEntries();
    }

    handleClearFilters() {
        this.selectedUserId = '';
        this.startDate = '';
        this.endDate = '';
        this.loadEntries();
    }

    handleRefresh() {
        this.loadEntries();
    }

    handleExportCsv() {
        if (!this.hasEntries) {
            return;
        }

        const rows = [[
            'Timestamp',
            'User',
            'Record Type',
            'Action',
            'Field',
            'Old Value',
            'New Value',
            'Summary'
        ]];

        this.entries.forEach(entry => {
            rows.push([
                this.formatCsvDate(entry.occurredAt),
                entry.userName || '',
                entry.recordType || '',
                entry.actionType || '',
                entry.fieldLabel || '',
                entry.oldValue == null ? '' : entry.oldValue,
                entry.newValue == null ? '' : entry.newValue,
                entry.summary || ''
            ]);
        });

        const csv = rows.map(row => row.map(cell => this.escapeCsv(cell)).join(',')).join('\n');
        const href = 'data:text/csv;charset=utf-8,' + encodeURIComponent(csv);

        const safeName =
            typeof this.automationName === 'string' && this.automationName
                ? this.automationName.replace(/[^a-zA-Z0-9_-]/g, '_')
                : 'automation';
        const stamp = new Date().toISOString().replace(/[:.]/g, '-');
        const link = document.createElement('a');
        link.setAttribute('href', href);
        link.setAttribute('download', `${safeName}_audit_${stamp}.csv`);
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
    }

    handleClose() {
        this._showModal = false;
        this.dispatchEvent(new CustomEvent('close'));
    }

    toDatetimeStart(dateStr) {
        if (!dateStr) {
            return null;
        }
        const d = new Date(`${dateStr}T00:00:00`);
        return Number.isNaN(d.getTime()) ? null : d.toISOString();
    }

    toDatetimeEnd(dateStr) {
        if (!dateStr) {
            return null;
        }
        const d = new Date(`${dateStr}T23:59:59`);
        return Number.isNaN(d.getTime()) ? null : d.toISOString();
    }

    formatCsvDate(iso) {
        if (!iso) {
            return '';
        }
        const d = new Date(iso);
        if (Number.isNaN(d.getTime())) {
            return '';
        }
        return d.toISOString();
    }

    escapeCsv(value) {
        if (value === null || value === undefined) {
            return '""';
        }
        const str = String(value).replace(/"/g, '""');
        return `"${str}"`;
    }
}
