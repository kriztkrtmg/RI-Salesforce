import { LightningElement, track } from 'lwc';

export default class Ri_SubmissionTab extends LightningElement {
    @track steps = [
        {
            label: 'Verify and provide additional quote information.',
            complete: true
        },
        {
            label: 'Provide your billing information.',
            complete: true
        },
        {
            label: 'Provide documents and compliance information.',
            complete: false
        }
    ];

    get processedSteps() {
        return this.steps.map((step, i) => {
            let iconClass = step.complete ? 'step-checkmark step-complete' : 'step-checkmark step-incomplete';
            let connectorClass = i === this.steps.length - 1 ? 'step-connector last-connector' : 'step-connector';
            return {
                ...step,
                icon: step.complete ? '✓' : '!',
                iconClass,
                badgeLabel: step.complete ? 'All Set' : 'Incomplete',
                badgeClass: step.complete ? 'all-set-badge' : 'incomplete-badge',
                connectorClass
            };
        });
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
}