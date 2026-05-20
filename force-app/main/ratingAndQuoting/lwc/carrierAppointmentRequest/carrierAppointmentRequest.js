import { LightningElement, api, wire, track } from 'lwc';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import REQUEST_OBJECT from '@salesforce/schema/Request__c';
import CARRIER_NEED from '@salesforce/schema/Request__c.Why_do_you_need_this_carrier__c';
import TARGET_CLIENT_TYPE from '@salesforce/schema/Request__c.Type_of_target_client__c';
import TARGETING_AREA from '@salesforce/schema/Request__c.Targeting_any_specific_area__c';
import createAppointmentRequestRecord from '@salesforce/apex/RI_RNQ_Controller.createAppointmentRequestRecord';

export default class CarrierAppointmentRequest extends LightningElement {

    @api accountId;
    @api policyType;
    @api quotingState;
    @track request = {};
    @track objectInfo;
    @track error;
    @track success = false;
    carrierNeedLabel;
    carrierNeedHelpText;
    targetClientTypeLabel;
    targetClientTypeHelpText;
    targetingAreaLabel;
    targetingAreaHelpText;

    @wire(getObjectInfo, { objectApiName: REQUEST_OBJECT })
    wiredObjectInfo({ error, data }) {
        if (data) {
            this.carrierNeedLabel = data.fields[CARRIER_NEED.fieldApiName].label;
            this.carrierNeedHelpText = data.fields[CARRIER_NEED.fieldApiName].inlineHelpText;
            this.targetClientTypeLabel = data.fields[TARGET_CLIENT_TYPE.fieldApiName].label;
            this.targetClientTypeHelpText = data.fields[TARGET_CLIENT_TYPE.fieldApiName].inlineHelpText;
            this.targetingAreaLabel = data.fields[TARGETING_AREA.fieldApiName].label;
            this.targetingAreaHelpText = data.fields[TARGETING_AREA.fieldApiName].inlineHelpText;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.objectInfo = undefined;
        }
    }

    get isInvalidRequest() {
        return !this.request.carrierNeed?.trim() || 
               !this.request.targetClientType?.trim() || 
               !this.request.targetingArea?.trim();
    }

    handleInputChange(event) {
        const { name, value } = event.target;
        this.request = { ...this.request, [name]: value };
    }

    handleCreateRequest() {
        this.dispatchEvent(new CustomEvent('setloading'));
        const payload = {};
        payload.whyDoYouNeedThisCarrier = this.request.carrierNeed?.trim();
        payload.typeOfTargetClient = this.request.targetClientType?.trim();
        payload.targetingAnySpecificArea = this.request.targetingArea?.trim();
        payload.carrierName = this.accountId;
        payload.stateAppliedFor = this.quotingState;
        payload.policyType = this.policyType;
        createAppointmentRequestRecord({requestData: payload})
        .then(() => {
            this.dispatchEvent(new CustomEvent('saverequest'));
        })
        .catch(error => {
            console.error('Error creating appointment request:', error);
            // Bubble the real DML reason up so the parent can render it in its
            // shared validationError banner (same surface as Start-Quoting errors).
            const message = error?.body?.message || error?.message || 'Failed to create appointment request.';
            this.dispatchEvent(new CustomEvent('requesterror', { detail: { message } }));
        })
        .finally(() => {
            this.handleCloseModal();
        });
    }

    handleCloseModal() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }
}