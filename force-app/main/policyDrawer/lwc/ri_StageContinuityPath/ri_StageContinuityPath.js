/**
 * @description Stage Continuity Path Component - displays policy stages in a path design
 * @author Binod Mishra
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
import { reduceErrors } from 'c/baseUtils';
import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.Name';
import EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import RECORD_TYPE_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordType.Name';
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';

const MESSAGES = {
    STAGE_UPDATE_SUCCESS: 'Policy stage updated successfully',
    STAGE_UPDATE_ERROR: 'Unable to update policy stage',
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
    @track accountId;
    @track policyName;
    @track expirationDate;
    @track recordTypeName;

    @track isSubmitPolicyModalOpen = false;
    @track isRenewPolicyModalOpen = false;
    @track isMarkAsLostModalOpen = false;
    @track isMarkAsLostLoading = false;

    // wire result for refreshApex
    wiredPolicyResult;

    // Getter to get effective policy ID (use recordId if policyId not provided)
    get effectivePolicyId() {
        return this.policyId || this.recordId;
    }

    // Getter to check if this policy is a child (LOB) policy based on record type
    get isChildPolicy() {
        return this.recordTypeName?.toUpperCase().includes('LOB') || false;
    }

    // Getter to convert single policyId to array for days since status change method
    get policyIds() {
        return this.effectivePolicyId ? [this.effectivePolicyId] : [];
    }

    @wire(getRecord, { 
        recordId: '$effectivePolicyId', 
        fields: [STATUS_FIELD, RECORD_TYPE_FIELD, CREATED_DATE_FIELD, ACCOUNT_FIELD, NAME_FIELD, EXPIRATION_DATE_FIELD, RECORD_TYPE_NAME_FIELD] 
    })
    wiredPolicy(result) {
        this.wiredPolicyResult = result;
        const { data, error } = result;
        if (data) {
            const newStatus = getFieldValue(data, STATUS_FIELD);
            // When status changes, refresh the days-in-stage wire to bust the cache
            if (this.currentStatus && this.currentStatus !== newStatus && this.wiredDaysInStageResult) {
                refreshApex(this.wiredDaysInStageResult);
            }
            this.currentStatus = newStatus;
            this.recordTypeId = getFieldValue(data, RECORD_TYPE_FIELD);
            this.createdDate = getFieldValue(data, CREATED_DATE_FIELD);
            this.accountId = getFieldValue(data, ACCOUNT_FIELD);
            this.policyName = getFieldValue(data, NAME_FIELD);
            this.expirationDate = getFieldValue(data, EXPIRATION_DATE_FIELD);
            this.recordTypeName = getFieldValue(data, RECORD_TYPE_NAME_FIELD);
        } else if (error) {
            // handle error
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
    wiredDaysInStage(result){
        this.wiredDaysInStageResult = result;
        const { data, error } = result;
        const policyId = this.effectivePolicyId;
        if (data !== undefined && policyId) {
            this.daysInStage = data[policyId] ?? null;
        } else if (error) {
            console.error('Error fetching days since status change:', error);
            this.daysInStage = null;
        } else {
            this.daysInStage = null;
        }
    }

    /** Called by parent components to refresh cached wire data after policy updates */
    @api
    async refresh() {
        await Promise.all([
            refreshApex(this.wiredPolicyResult),
            refreshApex(this.wiredDaysInStageResult)
        ]);
    }

    get stages() {
        if (!this.statusOptions || this.statusOptions.length === 0) {
            return [];
        }

        return this.statusOptions.map((status, index) => {
            const isActive = status.value === this.currentStatus;
            const isFirst = index === 0;
            const isLast = index === this.statusOptions.length - 1;
            const isClickable = !isActive && !this.isChildPolicy;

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

    get isRemarket() {
        return this.recordTypeName?.toLowerCase().includes('remarket') || false;
    }

    get selectedPolicy() {
        return {
            Id: this.effectivePolicyId,
            Name: this.policyName,
            VRNA__Expiration_Date__c: this.expirationDate,
        };
    }

    get markAsLostPipelineType() {
        return this.isRemarket ? 'renewal_pipeline' : null;
    }

    get hasDaysInStage() {
        // Always show days if we have either daysInStage or createdDate
        return (this.daysInStage !== null && this.daysInStage !== undefined) || this.createdDate;
    }

    get daysText() {
        let days = this.daysInStage;
        
        // If daysInStage is null or undefined, fallback to CreatedDate
        if (days === null || days === undefined ) {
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
        if (this.isLoading) {
            return;
        }

        if (this.isChildPolicy) {
            this.showToast('Stage cannot be changed for child policies', 'The stage of the child policy cannot be changed independently of the parent policy', 'warning');
            return;
        }

        const clickedStage = event.currentTarget.dataset.stage;
        if (clickedStage === this.currentStatus) {
            return;
        }

        const lowerStage = clickedStage.toLowerCase();

        //Terminal stages - open their respective modals
        if (lowerStage.includes('written (sold)')) {
            if (this.isRemarket) {
                this.isRenewPolicyModalOpen = true;
            } else {
                this.isSubmitPolicyModalOpen = true;
            }
            return;
        }

        if (lowerStage.includes('not written')) {
            this.isMarkAsLostModalOpen = true;
            return;
        }

        // regular stages - show confirmation modal
        this.selectedStage = clickedStage;
        this.isConfirmModalOpen = true;
    }

    // ==================== MODAL HANDLERS ====================
    handleCloseSubmitPolicyModal() {
        this.isSubmitPolicyModalOpen = false;
    }

    handleSubmissionBack() {
        this.isSubmitPolicyModalOpen = false;
    }

    handleSubmissionSaveAndExit() {
        this.isSubmitPolicyModalOpen = false;
        setTimeout(() => window.location.reload(), 2000);
    }

    handleCloseRenewPolicyModal() {
        this.isRenewPolicyModalOpen = false;
    }

    handlePolicyRenewed() {
        this.isRenewPolicyModalOpen = false;
        setTimeout(() => window.location.reload(), 2000);
    }

    handleCloseMarkAsLostModal() {
        this.isMarkAsLostModalOpen = false;
    }

    handleCancelMarkAsLost() {
        this.template.querySelector('[data-id="markAsLostModal"]').handleClose();
    }

    async handleMarkAsLost(event) {
        const lostPoliciesData = event.detail?.lostPoliciesData;
        if (!lostPoliciesData || lostPoliciesData.length === 0) {
            this.showToast('Error', 'No policy data provided', 'error');
            this.isMarkAsLostModalOpen = false;
            return;
        }

        this.isMarkAsLostLoading = true;
        try {
            await markAsLost({ requestDto: lostPoliciesData });
            this.isMarkAsLostModalOpen = false;
            this.showToast('Success', 'Policy marked as lost successfully', 'success');
            await refreshApex(this.wiredPolicyResult);
            await refreshApex(this.wiredDaysInStageResult);
            this.dispatchEvent(new CustomEvent('policyupdated', { bubbles: true, composed: true }));
        } catch (error) {
            this.handleError(error);
        } finally {
            this.isMarkAsLostLoading = false;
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

            //stop spinner before reloading
            this.isLoading = false;

            await refreshApex(this.wiredPolicyResult);
            await refreshApex(this.wiredDaysInStageResult);
            this.dispatchEvent(new CustomEvent('policyupdated', { bubbles: true, composed: true }));
            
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
        // reduceErrors extracts messages from all Salesforce error types:
        // - validation rules (body.output.errors)
        // - field-level errors (body.output.fieldErrors)
        // - page errors (body.pageErrors)
        // - DML/Apex errors (body.message)
        const errorMessages = reduceErrors(error);
        const message = errorMessages.length > 0
            ? errorMessages.join('. ')
            : MESSAGES.STAGE_UPDATE_ERROR;
        this.showToast('Error', message, 'error');
    }
}
