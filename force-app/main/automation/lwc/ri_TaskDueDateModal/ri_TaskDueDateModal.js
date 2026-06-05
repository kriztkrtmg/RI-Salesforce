import { LightningElement, api, track } from 'lwc';

export default class RI_TaskDueDateModal extends LightningElement {
    @api showModal = false;
    @api dueDateValue = '';
    @api dueDateLiteral = '';
    @api dynamicDays = '';

    @track internalDueDateValue = '';
    @track internalDueDateLiteral = '';
    @track internalDynamicDays = '';
    
    // Track previous values to detect changes
    previousDueDateValue = '';
    previousDueDateLiteral = '';
    previousDynamicDays = '';

    get dateLiteralOptions() {
        return [
            { label: 'Today', value: 'TODAY' }
            // { label: 'Yesterday', value: 'YESTERDAY' },
            // { label: 'Tomorrow', value: 'TOMORROW' },
            // { label: 'Last Week', value: 'LAST_WEEK' },
            // { label: 'This Week', value: 'THIS_WEEK' },
            // { label: 'Next Week', value: 'NEXT_WEEK' },
            // { label: 'Last Month', value: 'LAST_MONTH' },
            // { label: 'This Month', value: 'THIS_MONTH' },
            // { label: 'Next Month', value: 'NEXT_MONTH' },
            // { label: 'Last 90 Days', value: 'LAST_90_DAYS' },
            // { label: 'Next 90 Days', value: 'NEXT_90_DAYS' },
            // { label: 'Last 7 Days', value: 'N_DAYS_AGO:7' },
            // { label: 'Last 30 Days', value: 'N_DAYS_AGO:30' },
            // { label: 'Last 60 Days', value: 'N_DAYS_AGO:60' },
            // { label: 'Last 1 Week', value: 'N_WEEKS_AGO:1' },
            // { label: 'Last 2 Weeks', value: 'N_WEEKS_AGO:2' },
            // { label: 'Last 1 Month', value: 'N_MONTHS_AGO:1' },
            // { label: 'Last 3 Months', value: 'N_MONTHS_AGO:3' },
            // { label: 'Last 6 Months', value: 'N_MONTHS_AGO:6' },
            // { label: 'Last 1 Quarter', value: 'N_QUARTERS_AGO:1' },
            // { label: 'Last 2 Quarters', value: 'N_QUARTERS_AGO:2' },
            // { label: 'Last 1 Year', value: 'N_YEARS_AGO:1' },
            // { label: 'Last 2 Years', value: 'N_YEARS_AGO:2' },
            // { label: 'This Quarter', value: 'THIS_QUARTER' },
            // { label: 'Last Quarter', value: 'LAST_QUARTER' },
            // { label: 'Next Quarter', value: 'NEXT_QUARTER' },
            // { label: 'This Year', value: 'THIS_YEAR' },
            // { label: 'Last Year', value: 'LAST_YEAR' },
            // { label: 'Next Year', value: 'NEXT_YEAR' },
            // { label: 'This Fiscal Quarter', value: 'THIS_FISCAL_QUARTER' },
            // { label: 'Last Fiscal Quarter', value: 'LAST_FISCAL_QUARTER' },
            // { label: 'Next Fiscal Quarter', value: 'NEXT_FISCAL_QUARTER' },
            // { label: 'This Fiscal Year', value: 'THIS_FISCAL_YEAR' },
            // { label: 'Last Fiscal Year', value: 'LAST_FISCAL_YEAR' },
            // { label: 'Next Fiscal Year', value: 'NEXT_FISCAL_YEAR' }
        ];
    }

    get showDynamicDays() {
        return this.internalDueDateLiteral === 'TODAY';
    }

    // Local-date ISO (YYYY-MM-DD) without timezone shift. Used as the `min`
    // attribute on the date picker and as the cutoff in handleApply so admins
    // can't backdate a task. Bug #50.
    get todayIso() {
        const now = new Date();
        const offsetMs = now.getTimezoneOffset() * 60_000;
        return new Date(now.getTime() - offsetMs).toISOString().slice(0, 10);
    }

    get isValid() {
        if (this.internalDueDateValue) {
            return this.internalDueDateValue >= this.todayIso;
        }
        if (this.internalDueDateLiteral === 'TODAY') {
            const days = parseInt(this.internalDynamicDays, 10);
            return !this.internalDynamicDays || Number.isNaN(days) || days >= 0;
        }
        return Boolean(this.internalDueDateLiteral);
    }

    get isValidDisabled() {
        return !this.isValid;
    }

    get dueDatePreview() {
        if (this.internalDueDateValue) {
            return `Fixed date: ${this.internalDueDateValue}`;
        } else if (this.internalDueDateLiteral) {
            const literalLabel = this.dateLiteralOptions.find(option => option.value === this.internalDueDateLiteral)?.label || this.internalDueDateLiteral;
            if (this.internalDueDateLiteral === 'TODAY' && this.internalDynamicDays) {
                const days = parseInt(this.internalDynamicDays);
                const operator = days >= 0 ? '+' : '';
                return `Dynamic: ${literalLabel} ${operator}${days} days`;
            }
            return `Dynamic: ${literalLabel}`;
        }
        return '';
    }

    connectedCallback() {
        this.initializeValues();
    }

    renderedCallback() {
        // Only update internal values when API properties actually change (for edit/clone scenarios)
        if (this.dueDateValue !== this.previousDueDateValue ||
            this.dueDateLiteral !== this.previousDueDateLiteral ||
            this.dynamicDays !== this.previousDynamicDays) {
            this.initializeValues();
        }
    }

    initializeValues() {
        this.internalDueDateValue = this.dueDateValue || '';
        this.internalDueDateLiteral = this.dueDateLiteral || '';
        this.internalDynamicDays = this.dynamicDays || '';
        
        // Update previous values to track changes
        this.previousDueDateValue = this.dueDateValue || '';
        this.previousDueDateLiteral = this.dueDateLiteral || '';
        this.previousDynamicDays = this.dynamicDays || '';
    }

    handleDueDateChange(event) {
        this.internalDueDateValue = event.detail.value;
        // Clear literal when date is selected
        if (this.internalDueDateValue) {
            this.internalDueDateLiteral = '';
        }
    }

    handleDueDateLiteralChange(event) {
        this.internalDueDateLiteral = event.detail.value;
        // Clear date when literal is selected
        if (this.internalDueDateLiteral) {
            this.internalDueDateValue = '';
        }
    }

    handleDynamicDaysChange(event) {
        this.internalDynamicDays = event.detail.value;
    }

    handleApply() {
        if (this.isValid) {
            this.dispatchEvent(new CustomEvent('apply', {
                detail: {
                    dueDateValue: this.internalDueDateValue,
                    dueDateLiteral: this.internalDueDateLiteral,
                    dynamicDays: this.internalDynamicDays
                }
            }));
            this.handleCancel();
        }
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('cancel'));
    }

    // Public method to refresh values when modal opens
    @api refreshValues() {
        this.initializeValues();
    }
}
