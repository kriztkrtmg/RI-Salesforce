import { LightningElement, api, wire, track } from 'lwc';
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';

/** Matches VRNA__Policy__c.Detailed_Lost_Reason__c (Text 255) */
const DETAILED_LOST_REASON_MAX_LENGTH = 255;

export default class Ri_policyMarkAsLost extends LightningElement {
    @api policy = {};
    @api isLoading = false;
    @api pipelineType;
    @api isProspective = false;

    @track policyData = {
        lostReason: '',
        nextXDate: null,
        detailedLostReason: '',
        saveEffort: '',
        winback: false,
    };

    lostReasonOptions = [];

    @wire(getPicklistLabels, {
        sObjectName: 'VRNA__Policy__c',
        fieldApiNames: ['Lost_Reason__c'],
    })
    wiredPicklistValues({ data, error }) {
        if (data) {
            this.lostReasonOptions = Object.entries(data.Lost_Reason__c)
                .map(([label, value]) => ({ label, value }))
                .sort((a, b) => a.label.localeCompare(b.label));
        }
        if (error) {
            this.lostReasonOptions = [];
            console.error('Error fetching picklist values:', error);
        }
    }

    handleLostReasonChange(event) {
        this.policyData = {
            ...this.policyData,
            lostReason: event.detail.value,
        };
    }

    handleNextDateChange(event) {
        this.policyData = { ...this.policyData, nextXDate: event.target.value };
    }

    handleDetailedReasonChange(event) {
        this.policyData = {
            ...this.policyData,
            detailedLostReason: event.target.value,
        };
    }

    handleSaveEffortChange(event) {
        this.policyData = {
            ...this.policyData,
            saveEffort: event.target.value,
        };
    }

    handleWinbackChange(event) {
        const winback = event.target.checked;
        this.policyData = {
            ...this.policyData,
            winback,
            nextXDate: winback ? this.policyData.nextXDate : null,
        };
        if (winback) {
            // Wait for the Next X-date field to render, then scroll it into view
            setTimeout(() => {
                const body = this.template.querySelector('.body');
                if (body) {
                    body.scrollTop = body.scrollHeight;
                }
            }, 50);
        }
    }

    closeModal() {
        this.dispatchEvent(new CustomEvent('cancelmodal'));
    }

    handleMarkAsLost() {
        if (this.detailedLostReasonOverMax) {
            return;
        }
        try {
            const lostPoliciesData = [
                {
                    policyId: this.policy.Id,
                    lostReason: this.policyData.lostReason,
                    nextXDate: this.policyData.nextXDate,
                    detailedLostReason: this.policyData.detailedLostReason,
                    saveEffort: this.policyData.saveEffort,
                    winback: this.policyData.winback,
                    pipelineType: this.pipelineType,
                },
            ];
            this.dispatchEvent(
                new CustomEvent('markaslost', { detail: { lostPoliciesData } })
            );
            logInteraction({
                actionName: 'Policy Marked as Lost',
                description: 'Policy marked as lost and NextX date set.',
                numberOfRecords: 1,
            });
            this.dispatchEvent(new CustomEvent('closemodal'));
        } catch (error) {
            console.error('Error marking policy as lost:', error);
        }
    }

    get minDate() {
        const today = new Date();
        const year = today.getFullYear();
        const month = String(today.getMonth() + 1).padStart(2, '0');
        const day = String(today.getDate()).padStart(2, '0');
        return `${year}-${month}-${day}`;
    }

    get winbackTooltipText() {
        return 'Re-enters prospect pipeline on X-date (new opportunity for Written/Remarket).';
    }

    get detailedLostReasonLength() {
        return (this.policyData.detailedLostReason || '').length;
    }

    get detailedLostReasonOverMax() {
        return this.detailedLostReasonLength > DETAILED_LOST_REASON_MAX_LENGTH;
    }

    get detailedLostReasonCharCountLabel() {
        return `${this.detailedLostReasonLength}/${DETAILED_LOST_REASON_MAX_LENGTH} characters`;
    }

    get detailedLostReasonTextareaClass() {
        const base = 'custom-textarea custom-textarea-compact';
        return this.detailedLostReasonOverMax
            ? `${base} custom-textarea--invalid`
            : base;
    }

    get detailedLostReasonCounterClass() {
        return this.detailedLostReasonOverMax
            ? 'char-count char-count--invalid'
            : 'char-count';
    }

    get detailedLostReasonAriaInvalid() {
        return this.detailedLostReasonOverMax ? 'true' : 'false';
    }

    get isButtonDisabled() {
        const { lostReason, detailedLostReason, winback, nextXDate } =
            this.policyData;

        if (!lostReason || lostReason.trim() === '') return true;
        if (!detailedLostReason || detailedLostReason.trim() === '')
            return true;
        if (this.detailedLostReasonOverMax) return true;

        if (winback) {
            if (!nextXDate) return true;
            const nextXDateObj = new Date(nextXDate);
            const minDateObj = new Date(this.minDate);
            if (nextXDateObj < minDateObj) return true;
        }

        return this.isLoading;
    }
}
