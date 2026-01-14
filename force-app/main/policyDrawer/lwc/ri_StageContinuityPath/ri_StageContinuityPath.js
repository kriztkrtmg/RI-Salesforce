/**
 * @description Stage Continuity Path Component - displays policy stages in a path design
 * @author Renegade
 * @group Renewal Pipeline
 */
import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import RECORD_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordTypeId';
import getDaysSinceStatusChange from '@salesforce/apex/RI_RenewalPipelineUtils.getDaysSinceStatusChange';

export default class Ri_StageContinuityPath extends LightningElement {
    @api policyId;
    @track currentStatus;
    @track recordTypeId;
    @track statusOptions = [];
    @track daysInStage = null;

    // Getter to convert single policyId to array for days since status change method
    get policyIds() {
        return this.policyId ? [this.policyId] : [];
    }

    @wire(getRecord, { 
        recordId: '$policyId', 
        fields: [STATUS_FIELD, RECORD_TYPE_FIELD] 
    })
    wiredPolicy({ error, data }) {
        if (data) {
            this.currentStatus = getFieldValue(data, STATUS_FIELD);
            this.recordTypeId = getFieldValue(data, RECORD_TYPE_FIELD);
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
        if (data !== undefined && this.policyId) {
            this.daysInStage = data[this.policyId] || null;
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

        return this.statusOptions.map((status) => {
            const isActive = status.value === this.currentStatus;

            return {
                ...status,
                isActive,
                stageClass: isActive ? 'stage-box stage-box-active' : 'stage-box'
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

    get hasDaysInStage() {
        return this.daysInStage !== null && this.daysInStage !== undefined;
    }

    get daysText() {
        if (this.daysInStage === 1) {
            return 'since 1 day';
        }
        return `since ${this.daysInStage} days`;
    }
}
