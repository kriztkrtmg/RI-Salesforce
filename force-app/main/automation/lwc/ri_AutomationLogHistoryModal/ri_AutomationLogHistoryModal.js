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
        return {
            key: `${key}_${runNumber}`,
            jobId: key === 'NO_JOB_ID' ? null : key,
            runNumber,
            firstCreatedDate,
            entries
        };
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



