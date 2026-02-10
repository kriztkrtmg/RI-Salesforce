/**
 * @description Stage Continuity Path Component - displays policy stages in a path design
 * @author Renegade
 * @group Renewal Pipeline
 */
import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue, updateRecord } from 'lightning/uiRecordApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import RECORD_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordTypeId';
import CREATED_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.CreatedDate';
import ID_FIELD from '@salesforce/schema/VRNA__Policy__c.Id';
import getDaysSinceStatusChange from '@salesforce/apex/RI_RenewalPipelineUtils.getDaysSinceStatusChange';
import validateStageTransition from '@salesforce/apex/RI_PolicyStageService.validateStageTransition';

const MESSAGES = {
    STAGE_UPDATE_SUCCESS: 'Policy stage updated successfully',
    STAGE_UPDATE_ERROR: 'Unable to update policy stage',
    CONFIRM_MESSAGE: 'Are you sure you want to change the stage from',
    SPECIAL_ACTION_WON: 'Please use the Won/Mark as Renewed button in the header to change to this stage',
    SPECIAL_ACTION_LOST: 'Please use the Lost button in the header to change to this stage'
};

export default class Ri_StageContinuityPath extends LightningElement {
    @api policyId;
    @api recordId; // Automatically provided by Lightning Record Pages
    @track currentStatus;
    @track recordTypeId;
    @track statusOptions = [];
    @track daysInStage = null;
    @track createdDate = null;

    @track isLoading = false;
    @track selectedStage = null;
    @track isConfirmModalOpen = false;

    // wire result for refreshApex
    wiredPolicyResult;

    // Getter to get effective policy ID (use recordId if policyId not provided)
    get effectivePolicyId() {
        return this.policyId || this.recordId;
    }

    // Getter to convert single policyId to array for days since status change method
    get policyIds() {
        return this.effectivePolicyId ? [this.effectivePolicyId] : [];
    }

    @wire(getRecord, { 
        recordId: '$effectivePolicyId', 
        fields: [STATUS_FIELD, RECORD_TYPE_FIELD, CREATED_DATE_FIELD] 
    })
    wiredPolicy(result) {
        this.wiredPolicyResult = result;
        const { data, error } = result;
        if (data) {
            this.currentStatus = getFieldValue(data, STATUS_FIELD);
            this.recordTypeId = getFieldValue(data, RECORD_TYPE_FIELD);
            this.createdDate = getFieldValue(data, CREATED_DATE_FIELD);
        } else if (error) {
            console.error('Error fetching policy:', error);
        }
    }

    @wire(getPicklistValues, { 
        recordTypeId: '$recordTypeId', 
        fieldApiName: STATUS_FIELD 
    })
    wiredStatusPicklist({ error, data }) {
        if (data) {
            this.statusOptions = data.values.map(item => ({
                label: item.label,
                value: item.value
            }));
        } else if (error) {
            console.error('Error fetching status picklist:', error);
        }
    }

    @wire(getDaysSinceStatusChange, { policyIds: '$policyIds' })
    wiredDaysInStage({ error, data }) {
        const policyId = this.effectivePolicyId;
        if (data !== undefined && policyId) {
            this.daysInStage = data[policyId] || null;
        } else if (error) {
            console.error('Error fetching days since status change:', error);
            this.daysInStage = null;
        } else {
            this.daysInStage = null;
        }
    }

    get stages() {
        if (!this.statusOptions || this.statusOptions.length === 0) {
            return [];
        }

        return this.statusOptions.map((status, index) => {
            const isActive = status.value === this.currentStatus;
            const isFirst = index === 0;
            const isLast = index === this.statusOptions.length - 1;
            const isClickable = !isActive;

            let stepClass = 'progress-step';
            if (isActive) {
                stepClass += ' active';
            }
            if (isFirst) {
                stepClass += ' first-step';
            }
            if (isLast) {
                stepClass += ' last-step';
            }
            if (isClickable) {
                stepClass += ' clickable';
            }

            // Truncate label to 10 characters for display
            const displayLabel = status.label.length > 11 
                ? status.label.substring(0, 11) + '...' 
                : status.label;

            return {
                ...status,
                displayLabel,
                isActive,
                isClickable,
                stepClass
            };
        });
    }

    get currentStageLabel() {
        if (!this.currentStatus || !this.statusOptions) {
            return 'Unknown';
        }
        const currentStage = this.statusOptions.find(s => s.value === this.currentStatus);
        return currentStage ? currentStage.label : this.currentStatus;
    }

    get confirmationMessage() {
        if (!this.currentStatus || !this.selectedStage) return '';
        return `${MESSAGES.CONFIRM_MESSAGE} "${this.currentStatus}" to "${this.selectedStage}"?`;
    }

    get selectedStageLabel() {
        if (!this.selectedStage) return '';
        const stage = this.statusOptions.find(s => s.value === this.selectedStage);
        return stage ? stage.label : this.selectedStage;
    }

    calculateDaysBetween(date1, date2) {
        const MS_PER_DAY = 1000 * 60 * 60 * 24;
        if (!date1 || !date2) return null;
        const d1 = this.toMidnight(new Date(date1));
        const d2 = this.toMidnight(new Date(date2));
        return Math.floor((d2 - d1) / MS_PER_DAY);
    }

    toMidnight(date) {
        date.setHours(0, 0, 0, 0);
        return date;
    }

    get hasDaysInStage() {
        // Always show days if we have either daysInStage or createdDate
        return (this.daysInStage !== null && this.daysInStage !== undefined) || this.createdDate;
    }

    get daysText() {
        let days = this.daysInStage;
        
        // If daysInStage is null or 0, fallback to CreatedDate
        if (days === null || days === undefined || days === 0) {
            if (this.createdDate) {
                days = this.calculateDaysBetween(this.createdDate, new Date());
            }
        }
        
        // Handle null/undefined/negative days
        if (days === null || days === undefined || days < 0) {
            days = 0;
        }
        
        // Format text
        if (days === 0) {
            return 'Today';
        } else if (days === 1) {
            return 'since 1 day';
        } else {
            return `since ${days} days`;
        }
    }

    handleStageClick(event) {
        if (this.isLoading) 
            return;
        const clickedStage = event.currentTarget.dataset.stage;
        if (clickedStage === this.currentStatus) {
            return;
        }
        this.selectedStage = clickedStage;
        this.validateAndProceed();
    }

    async validateAndProceed() {
        this.isLoading = true;
        try {
            const validationResult = await validateStageTransition({
                policyId: this.recordId,
                targetStage: this.selectedStage
            });

            if (validationResult.requiresSpecialAction) {
                const message = validationResult.specialActionType === 'won' 
                    ? MESSAGES.SPECIAL_ACTION_WON
                    : MESSAGES.SPECIAL_ACTION_LOST;
                this.showToast('Info', message, 'info');
                this.resetState();
                return;
            }

            if (!validationResult.isValid) {
                this.showToast('Error', validationResult.errorMessage, 'error');
                this.resetState();
                return;
            }

            // Show confirmation modal
            this.isConfirmModalOpen = true;

        } catch (error) {
            this.handleError(error);
            this.resetState();
        } finally {
            this.isLoading = false;
        }
    }

    handleConfirmCancel() {
        this.isConfirmModalOpen = false;
        this.resetState();
    }

    async handleConfirmProceed() {
        this.isConfirmModalOpen = false;
        await this.performStageUpdate();
    }

    async performStageUpdate() {
        this.isLoading = true;
        try {
            const fields = {};
            fields[ID_FIELD.fieldApiName] = this.effectivePolicyId;
            fields[STATUS_FIELD.fieldApiName] = this.selectedStage;

            await updateRecord({ fields });
            this.showToast('Success', MESSAGES.STAGE_UPDATE_SUCCESS, 'success');
            await refreshApex(this.wiredPolicyResult);

        } catch (error) {
            this.handleError(error);
            this.resetState();
        } finally {
            this.isLoading = false;
            this.resetState();
        }
    }

    resetState() {
        this.selectedStage = null;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title, 
            message,
            variant
        }));
    }

    handleError(error) {
        const message = error?.body?.message || 
                       error?.message || 
                       MESSAGES.STAGE_UPDATE_ERROR;
        this.showToast('Error', message, 'error');
    }
}
