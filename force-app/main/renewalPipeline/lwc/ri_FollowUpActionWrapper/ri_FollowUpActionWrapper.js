import { LightningElement, api, wire, track } from 'lwc';
import updateFollowUp from '@salesforce/apex/RI_PolicyPipelineExtractor.updateFollowUp';
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { getRecord, getRecordNotifyChange } from 'lightning/uiRecordApi';

const POLICY_FIELDS = [
    'VRNA__Policy__c.Id',
    'VRNA__Policy__c.Name',
    'VRNA__Policy__c.VRNA__Status__c',
    'VRNA__Policy__c.Policy_Follow_Up_Date__c',
    'VRNA__Policy__c.Policy_Follow_Up_Reason__c',
    'VRNA__Policy__c.Policy_Follow_Up_Notes__c',
    'VRNA__Policy__c.NB_Policy_Follow_Up_Date__c',
    'VRNA__Policy__c.NB_Policy_Follow_Up_Reason__c',
    'VRNA__Policy__c.NB_Policy_Follow_Up_Notes__c',
    'VRNA__Policy__c.Cancellation_Policy_Follow_Up_Date__c',
    'VRNA__Policy__c.Cancellation_Policy_Follow_Up_Reason__c',
    'VRNA__Policy__c.Cancellation_Policy_Follow_Up_Notes__c',
    'VRNA__Policy__c.VRNA__Effective_Date__c',
    'VRNA__Policy__c.VRNA__Expiration_Date__c',
    'VRNA__Policy__c.VRNA__Superseded_By__c',
    'VRNA__Policy__c.VRNA__Superseded_By__r.Policy_Follow_Up_Date__c',
    'VRNA__Policy__c.VRNA__Superseded_By__r.Policy_Follow_Up_Reason__c',
    'VRNA__Policy__c.VRNA__Superseded_By__r.VRNA__Effective_Date__c',
    'VRNA__Policy__c.VRNA__Prior_Expired_Policy__c',
    'VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.VRNA__Status__c',
    'VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c'
];

export default class Ri_FollowUpActionWrapper extends LightningElement {

    loading = false;
    @api recordId;
    @api hideCard = false;
    /**
     * Pipeline context: 'new_business' | 'cancellation' | undefined (renewal/default)
     */
    @api pipelineType;
    policyDataReady = false;
    @track openFollowUpModal = false;
    @track policyData = [];

    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredRecord({ error, data }) {
        if (data) {
            const policy = {
                Id: data.fields.Id.value,
                Name: data.fields.Name.value,
                VRNA__Status__c: data.fields.VRNA__Status__c?.value,
                Policy_Follow_Up_Date__c: data.fields.Policy_Follow_Up_Date__c?.value,
                Policy_Follow_Up_Reason__c: data.fields.Policy_Follow_Up_Reason__c?.value,
                Policy_Follow_Up_Notes__c: data.fields.Policy_Follow_Up_Notes__c?.value,
                NB_Policy_Follow_Up_Date__c: data.fields.NB_Policy_Follow_Up_Date__c?.value,
                NB_Policy_Follow_Up_Reason__c: data.fields.NB_Policy_Follow_Up_Reason__c?.value,
                NB_Policy_Follow_Up_Notes__c: data.fields.NB_Policy_Follow_Up_Notes__c?.value,
                Cancellation_Policy_Follow_Up_Date__c: data.fields.Cancellation_Policy_Follow_Up_Date__c?.value,
                Cancellation_Policy_Follow_Up_Reason__c: data.fields.Cancellation_Policy_Follow_Up_Reason__c?.value,
                Cancellation_Policy_Follow_Up_Notes__c: data.fields.Cancellation_Policy_Follow_Up_Notes__c?.value,
                VRNA__Effective_Date__c: data.fields.VRNA__Effective_Date__c?.value,
                VRNA__Expiration_Date__c: data.fields.VRNA__Expiration_Date__c?.value,
                VRNA__Superseded_By__c: data.fields.VRNA__Superseded_By__c?.value,
                VRNA__Superseded_By__r: data.fields.VRNA__Superseded_By__r?.value ? {
                    Policy_Follow_Up_Date__c: data.fields.VRNA__Superseded_By__r.value.fields?.Policy_Follow_Up_Date__c?.value,
                    Policy_Follow_Up_Reason__c: data.fields.VRNA__Superseded_By__r.value.fields?.Policy_Follow_Up_Reason__c?.value,
                    VRNA__Effective_Date__c: data.fields.VRNA__Superseded_By__r.value.fields?.VRNA__Effective_Date__c?.value
                } : null,
                VRNA__Prior_Expired_Policy__c: data.fields.VRNA__Prior_Expired_Policy__c?.value,
                VRNA__Prior_Expired_Policy__r: data.fields.VRNA__Prior_Expired_Policy__r?.value ? {
                    VRNA__Status__c: data.fields.VRNA__Prior_Expired_Policy__r.value.fields?.VRNA__Status__c?.value,
                    VRNA__Expiration_Date__c: data.fields.VRNA__Prior_Expired_Policy__r.value.fields?.VRNA__Expiration_Date__c?.value
                } : null
            };
            this.policyData = [policy];
            this.policyDataReady = true;
        } else if (error) {
            this.policyDataReady = false;
        }
    }

    handleOpen() {
        if (this.policyDataReady) {
            this.openFollowUpModal = true;
        } else {
            this.showToast('Error', 'Failed to load update component. Please try again later or contact support.', 'error');
        }
    }

    handleCloseFollowUpModal() {
        this.openFollowUpModal = false;
    }

    async handleUpdateFollowUp(event) {
        this.loading = true;
        const updateFollowUpData = event.detail.updateFollowUpData;
        try {
            await updateFollowUp({
                requestDto: updateFollowUpData,
            });
            this.showToast(
                'Success',
                'Follow up updated successfully',
                'success'
            );
            this.handleCloseFollowUpModal();
            // Refresh the record data without reloading the page
            getRecordNotifyChange([{ recordId: this.recordId }]);
            this.dispatchEvent(new CustomEvent('followupupdated'));
        } catch (error) {
            this.showToast(
                'Error',
                'Error updating follow up: ' + (error?.body?.message || error?.message || 'Unknown error'),
                'error'
            );
        } finally {
            this.loading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}
