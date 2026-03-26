import { LightningElement, api } from 'lwc';

export default class Ri_AutomationLogHistoryModal extends LightningElement {
    @api showModal = false;
    @api automationName;
    @api logs = [];
    @api isLoading = false;

    get hasLogs() {
        return Array.isArray(this.logs) && this.logs.length > 0;
    }

    /**
     * Groups log entries by jobId (one group per batch run), in the
     * same order they are returned from Apex (already ordered by jobId, createdDate).
     * Entries without a jobId are grouped together into a final run.
     */
    get groupedRuns() {
        if (!Array.isArray(this.logs) || !this.logs.length) {
            return [];
        }

        const runs = [];
        let currentKey = null;
        let currentEntries = [];
        // Logs are returned DESC (newest first); we group by jobId so first group = most recent run
        this.logs.forEach((log) => {
            const key = log.jobId ? log.jobId : 'NO_JOB_ID';

            if (currentKey !== null && key !== currentKey) {
                runs.push(this.buildRun(runs.length + 1, currentKey, currentEntries));
                currentEntries = [];
            }

            currentKey = key;
            currentEntries.push({
                ...log,
                statusClass: this.getStatusClass(log.status)
            });
        });

        if (currentEntries.length) {
            runs.push(this.buildRun(runs.length + 1, currentKey, currentEntries));
        }

        return runs;
    }

    buildRun(runNumber, key, entries) {
        const firstCreatedDate = entries[0] && entries[0].createdDate ? entries[0].createdDate : null;
        const emailCount = entries.filter((e) => e.action === 'Email Sent').length;
        const smsCount = entries.filter((e) => e.action === 'SMS Sent').length;
        const taskCount = entries.filter((e) => e.action === 'Task Created').length;
        const noCommCount = entries.filter((e) => e.action === 'No communication').length;
        const successCount = entries.filter(
            (e) => (e.status || '').toLowerCase() === 'success'
        ).length;
        const failedCount = entries.length - successCount;

        return {
            key: `${key}_${runNumber}`,
            jobId: key === 'NO_JOB_ID' ? null : key,
            runNumber,
            firstCreatedDate,
            emailCount,
            smsCount,
            taskCount,
            successCount,
            failedCount,
            totalCount: entries.length,
            noCommCount,
            entries
        };
    }

    /**
     * Downloads a single run (all logs for a specific jobId) as CSV.
     * This is wired to the Download button on each history card.
     */
    handleDownloadCsv(event) {
        const runKey = event && event.currentTarget ? event.currentTarget.dataset.runKey : null;
        const runs = this.groupedRuns;

        if (!runKey || !Array.isArray(runs)) {
            return;
        }

        const run = runs.find((r) => r.key === runKey);
        if (!run || !Array.isArray(run.entries) || !run.entries.length) {
            return;
        }

        const rows = [];
        rows.push([
            'Job Id',
            'Run Number',
            'Time',
            'Action',
            'Status',
            'Related Record Type',
            'Related Record Url',
            'Policy Name',
            'Account Name',
            'Details'
        ]);

        run.entries.forEach((log) => {
            rows.push([
                run.jobId || '',
                run.runNumber,
                log.createdDate || '',
                log.action || '',
                log.status || '',
                log.relatedRecordType || '',
                log.relatedRecordUrl || '',
                log.policyName || '',
                log.accountName || '',
                log.description || ''
            ]);
        });

        const csvContent = rows.map((row) => row.map((cell) => this.escapeCsv(cell)).join(',')).join('\n');
        const encodedUri = 'data:text/csv;charset=utf-8,' + encodeURIComponent(csvContent);

        const link = document.createElement('a');
        const safeJobId = (run.jobId || 'no_job').toString().replace(/[^a-zA-Z0-9_-]/g, '_');
        const baseName =
            typeof this.automationName === 'string'
                ? this.automationName.replace(/[^a-zA-Z0-9_-]/g, '_')
                : 'automation';
        link.setAttribute('href', encodedUri);
        link.setAttribute('download', `${baseName}_run${run.runNumber}_${safeJobId}.csv`);
        document.body.appendChild(link);
        link.click();
        document.body.removeChild(link);
    }

    escapeCsv(value) {
        if (value === null || value === undefined) {
            return '""';
        }
        const stringValue = String(value);
        const escaped = stringValue.replace(/"/g, '""');
        return `"${escaped}"`;
    }

    handleCloseModal() {
        this.showModal = false;
        this.dispatchEvent(new CustomEvent('close'));
    }

    getStatusClass(status) {
        const base = 'slds-badge';
        if (!status) {
            return base;
        }
        const normalized = status.toLowerCase();
        if (normalized === 'success') {
            return `${base} slds-theme_success`;
        }
        if (normalized === 'failed' || normalized === 'error') {
            return `${base} slds-theme_error`;
        }
        return base;
    }
}



