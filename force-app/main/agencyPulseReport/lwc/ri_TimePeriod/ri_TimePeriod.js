import { LightningElement, api, track } from 'lwc';

export default class Ri_TimePeriod extends LightningElement {
    @api selectedPeriodType = '';
    @api selectedPeriodValue = '';

    periodTypeOptions = [
        { label: 'Monthly', value: 'Monthly' },
        { label: 'Quarterly', value: 'Quarterly' },
        { label: 'Yearly', value: 'Yearly' }
    ];

    allMonths = [
        { label: 'January', value: 'January' },
        { label: 'February', value: 'February' },
        { label: 'March', value: 'March' },
        { label: 'April', value: 'April' },
        { label: 'May', value: 'May' },
        { label: 'June', value: 'June' },
        { label: 'July', value: 'July' },
        { label: 'August', value: 'August' },
        { label: 'September', value: 'September' },
        { label: 'October', value: 'October' },
        { label: 'November', value: 'November' },
        { label: 'December', value: 'December' }
    ];

    allQuarters = [
        { label: 'Q1 (Jan-Mar)', value: 'Jan-Mar' },
        { label: 'Q2 (Apr-Jun)', value: 'Apr-Jun' },
        { label: 'Q3 (Jul-Sep)', value: 'Jul-Sep' },
        { label: 'Q4 (Oct-Dec)', value: 'Oct-Dec' }
    ];
    
    @track internalPeriodType = '';
    @track internalPeriodValue = '';

    connectedCallback() {
        this.internalPeriodType = this.selectedPeriodType;
        this.internalPeriodValue = this.selectedPeriodValue;
    }

    // Get months up to current month
    get monthOptions() {
        const currentMonth = new Date().getMonth();
        return this.allMonths.slice(0, currentMonth + 1);
    }

    // Get quarters up to current quarter
    get quarterOptions() {
        const currentMonth = new Date().getMonth();
        const currentQuarter = Math.floor(currentMonth / 3);
        return this.allQuarters.slice(0, currentQuarter + 1);
    }
    
    get periodValueOptions() {
        if (this.internalPeriodType === 'Monthly') {
            return this.monthOptions;
        } else if (this.internalPeriodType === 'Quarterly') {
            return this.quarterOptions;
        } else if (this.internalPeriodType === 'Yearly') {
            const currentYear = new Date().getFullYear();
            const previousYear = currentYear - 1;
            return [
                { label: currentYear.toString(), value: currentYear.toString() },
                { label: previousYear.toString(), value: previousYear.toString() }
            ];
        } else {
            return [];
        }
    }

    // Show second question only when period type is selected
    get showPeriodValueQuestion() {
        return this.internalPeriodType && this.periodValueOptions.length > 0;
    }

    // Labels for questions
    get periodTypeLabel() {
        return 'Select Reporting Period Type';
    }

    get periodValueLabel() {
        if (this.internalPeriodType === 'Monthly') {
            return 'Select Month';
        } else if (this.internalPeriodType === 'Quarterly') {
            return 'Select Quarter';
        } else if (this.internalPeriodType === 'Yearly') {
            return 'Select Year';
        }
        return 'Select Period';
    }

    handlePeriodTypeChange(event) {
        this.internalPeriodType = event.detail.value;
        // Reset period value when type changes
        this.internalPeriodValue = '';
    }

    handlePeriodValueChange(event) {
        this.internalPeriodValue = event.detail.value;
    }

    handleApply(event) {
        // Validate both selections are made
        if (!this.internalPeriodType || !this.internalPeriodValue) {
            // You might want to show a toast message here
            return;
        }

         // Dispatch event with selected values
        this.dispatchEvent(new CustomEvent('selectperiod', {
            detail: {
                periodType: this.internalPeriodType,
                periodValue: this.internalPeriodValue
            }
        }));
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }
}