import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_dateRangeSelector extends LightningElement {
    @api startDate;
    @api endDate;

    get hasDateRange() {
        return this.startDate && this.endDate;
    }

    get formattedStartDate() {
        return this.startDate ? new Date(this.startDate).toLocaleDateString() : '';
    }

    get formattedEndDate() {
        return this.endDate ? new Date(this.endDate).toLocaleDateString() : '';
    }

    handleStartDateChange(event) {
        this.startDate = event.target.value;
    }

    handleEndDateChange(event) {
        this.endDate = event.target.value;
    }

    applyDateFilter() {
        if (this.startDate && this.endDate) {
            // Validate date range
            const start = new Date(this.startDate);
            const end = new Date(this.endDate);

            if (start > end) {
                // Show error message
                const evt = new ShowToastEvent({
                    title: 'Invalid Date Range',
                    message: 'Start date cannot be after end date',
                    variant: 'error',
                });
                this.dispatchEvent(evt);
                return;
            }
        }

        // Dispatch custom event with date range
        const dateRangeEvent = new CustomEvent('daterangechange', {
            detail: {
                startDate: this.startDate,
                endDate: this.endDate
            }
        });
        this.dispatchEvent(dateRangeEvent);
    }
}
