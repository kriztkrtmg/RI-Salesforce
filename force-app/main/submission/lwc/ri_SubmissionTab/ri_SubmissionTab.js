import { LightningElement, track, api } from 'lwc';

export default class Ri_SubmissionTab extends LightningElement {
    @api wonQuotes = [];
    @track steps = [
        {
            label: 'Verify and provide policy information.',
            state: 'complete'
        },
        {
            label: 'Provide your billing information.',
            state: 'incomplete'
        },
        {
            label: 'Provide documents and compliance information.',
            state: 'new'
        }
    ];

    get firstWonQuote() {
        return this.wonQuotes && this.wonQuotes.length > 0 ? this.wonQuotes[0] : null;
    }

    get carrierName() {
        return this.firstWonQuote ? this.firstWonQuote.CarrierName : 'N/A';
    }

    get premium() {
        return this.firstWonQuote ? this.firstWonQuote.Premium__c : 'N/A';
    }

    get effectiveDate() {
        // You can add logic here to get the effective date from the quote or policy
        // For now, returning a placeholder
        return '04/03/2025';
    }

    get processedSteps() {
        return this.steps.map((step, i) => {
            let icon = '';
            let iconClass = 'step-checkmark';
            let badgeLabel = '';
            let badgeClass = '';
            let showBadge = false;
            let showEdit = false;
            let showAdd = false;

            if (step.state === 'complete') {
                icon = '✓';
                iconClass += ' step-complete';
                badgeLabel = 'All Set';
                badgeClass = 'all-set-badge';
                showBadge = true;
                showEdit = true;
            } else if (step.state === 'incomplete') {
                icon = '!';
                iconClass += ' step-incomplete';
                badgeLabel = 'Incomplete';
                badgeClass = 'incomplete-badge';
                showBadge = true;
                showEdit = true;
            } else if (step.state === 'new') {
                icon = '✓';
                iconClass += ' step-new';
                showAdd = true;
            }

            let connectorClass = i === this.steps.length - 1 ? 'step-connector last-connector' : 'step-connector';

            return {
                ...step,
                icon,
                iconClass,
                badgeLabel,
                badgeClass,
                showBadge,
                showEdit,
                showAdd,
                connectorClass
            };
        });
    }

    connectedCallback() {
        console.log('Won Quotes', JSON.stringify(this.wonQuotes));
        console.log('First Won Quote:', this.firstWonQuote);
        console.log('Carrier Name:', this.carrierName);
        console.log('Premium:', this.premium);
    }

    
    hasConnector(i) {
        return i < this.steps.length - 1;
    }

    getStepIcon(step) {
        return step.complete ? '✓' : '!';
    }

    getStepClass(step) {
        return step.complete ? 'step-checkmark step-complete' : 'step-checkmark step-incomplete';
    }

    handleAddDetails() {
        console.log('Add Details');
    }

}