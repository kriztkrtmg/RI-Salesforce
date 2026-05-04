import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import triggerCommissionSync from '@salesforce/apex/RI_CommissionSyncController.triggerCommissionSync';
import getSyncStatus from '@salesforce/apex/RI_CommissionSyncController.getSyncStatus';

export default class Ri_commissionSyncTrigger extends LightningElement {
    @track isProcessing = false;
    @track remainingSeconds = 0;
    @track lockedByName;
    @track lastError;

    tickerId;

    connectedCallback() {
        this.refreshStatus();
    }

    disconnectedCallback() {
        this.clearTicker();
    }

    get isLocked() {
        return this.remainingSeconds > 0;
    }

    get buttonLabel() {
        if (this.isProcessing) {
            return 'Submitting...';
        }
        if (this.isLocked) {
            return `Next sync available in ${this.formattedRemaining}`;
        }
        return 'Run Commission Sync';
    }

    get buttonDisabled() {
        return this.isProcessing || this.isLocked;
    }

    get formattedRemaining() {
        const total = Math.max(0, this.remainingSeconds);
        const mm = String(Math.floor(total / 60)).padStart(2, '0');
        const ss = String(total % 60).padStart(2, '0');
        return `${mm}:${ss}`;
    }

    get lockStatusLine() {
        if (!this.isLocked || !this.lockedByName) {
            return null;
        }
        return `Last triggered by ${this.lockedByName}`;
    }

    refreshStatus() {
        getSyncStatus()
            .then((status) => {
                this.applyStatus(status);
            })
            .catch((error) => {
                // Status read is best-effort; don't block the user on it.
                console.error('getSyncStatus failed', error);
            });
    }

    applyStatus(status) {
        if (!status || !status.locked) {
            this.remainingSeconds = 0;
            this.lockedByName = undefined;
            this.clearTicker();
            return;
        }
        this.remainingSeconds = Number(status.remainingSeconds) || 0;
        this.lockedByName = status.lastTriggeredByUserName;
        this.startTicker();
    }

    startTicker() {
        this.clearTicker();
        this.tickerId = setInterval(() => {
            if (this.remainingSeconds <= 1) {
                this.remainingSeconds = 0;
                this.lockedByName = undefined;
                this.clearTicker();
                return;
            }
            this.remainingSeconds -= 1;
        }, 1000);
    }

    clearTicker() {
        if (this.tickerId) {
            clearInterval(this.tickerId);
            this.tickerId = undefined;
        }
    }

    handleClick() {
        if (this.buttonDisabled) {
            return;
        }
        this.isProcessing = true;
        this.lastError = undefined;

        triggerCommissionSync()
            .then((result) => {
                const cooldown = (result && result.cooldownSeconds) || 900;
                this.remainingSeconds = cooldown;
                this.lockedByName = undefined;
                this.startTicker();
                this.showToast(
                    'Submitted',
                    (result && result.message) ||
                        'Commission sync has been triggered. You will receive an email when it completes.',
                    'success',
                    'sticky'
                );
                // Re-pull server state so the "triggered by" name matches what's in cache.
                this.refreshStatus();
            })
            .catch((error) => {
                const message = this.extractErrorMessage(error);
                this.lastError = message;
                this.showToast('Unable to trigger commission sync', message, 'error', 'sticky');
            })
            .finally(() => {
                this.isProcessing = false;
            });
    }

    dismissError() {
        this.lastError = undefined;
    }

    extractErrorMessage(error) {
        if (!error) {
            return 'Unknown error';
        }
        if (error.body) {
            if (typeof error.body.message === 'string') {
                return error.body.message;
            }
            if (Array.isArray(error.body)) {
                return error.body.map((e) => e.message).join(', ');
            }
        }
        return error.message || 'Unknown error';
    }

    showToast(title, message, variant, mode) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant, mode }));
    }
}
