import createServiceRequest from '@salesforce/apex/RI_ServiceRequestController.createServiceRequest';
import { MessageContext } from 'lightning/messageService';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { LightningElement, track, wire } from 'lwc';

export default class Ri_CreateServiceRequest extends LightningElement {
    @track serviceRequestType = '';
    @track subType = '';
    @track priority = '';
    @track details = '';
    @track policyId = '';
    @track policyName = '';
    @track serviceRequestTypeOptions = [];
    @track subTypeOptions = [];
    @track priorityOptions = [
        { label: 'High', value: 'High' },
        { label: 'Normal', value: 'Normal' },
        { label: 'Low', value: 'Low' }
    ];

    @wire(MessageContext)
    messageContext;

    subTypeMap = {
        'Cancellation': [
            { label: 'Insured Request', value: 'Insured Request' },
            { label: 'Underwriting', value: 'Underwriting' },
            { label: 'Non-Pay', value: 'Non-Pay' },
            { label: 'AOR / BOR', value: 'AOR / BOR' }
        ],
        'Certificates': [
            { label: 'COI / POI', value: 'COI / POI' },
            { label: 'Auto ID Cards / Dec pages', value: 'Auto ID Cards / Dec pages' }
        ]
    };

    serviceRequestTypeOptions = [
        { label: 'Cancellation', value: 'Cancellation' },
        { label: 'Mortgagee Change', value: 'Mortgagee Change' },
        { label: 'Billing Inquiry', value: 'Billing Inquiry' },
        { label: 'Change Request', value: 'Change Request' },
        { label: 'Certificates', value: 'Certificates' },
        { label: 'Carrier Underwriting Memos', value: 'Carrier Underwriting Memos' },
        { label: 'Policy Related Query', value: 'Policy Related Query' },
        { label: 'Renewal Query', value: 'Renewal Query' },
        { label: 'Remarket Request', value: 'Remarket Request' },
        { label: 'Claim', value: 'Claim' }
    ];

    handlePolicyChange(event) {
        this.policyId = event.detail.recordId;
    }

    handleServiceRequestTypeChange(event) {
        this.serviceRequestType = event.detail.value;
        this.updateSubTypeOptions();
    }

    updateSubTypeOptions() {
        if (this.subTypeMap[this.serviceRequestType]) {
            this.subTypeOptions = this.subTypeMap[this.serviceRequestType];
        } else {
            this.subTypeOptions = [{ label: 'N/A', value: 'N/A' }];
        }
        this.subType = this.subTypeOptions[0].value;
    }

    handleSubTypeChange(event) {
        this.subType = event.detail.value;
    }

    handlePriorityChange(event) {
        this.priority = event.detail.value;
    }

    handleDetailsChange(event) {
        this.details = event.target.value;
    }

    handleSubmitServiceRequest() {
        createServiceRequest({ 
            serviceRequest: {
                serviceRequestType: this.serviceRequestType,
                subType: this.subType,
                priority: this.priority,
                details: this.details,
                policyId: this.policyId
            }
        })
        .then(() => {
            alert("Submitted")
            console.log('Service Request created successfully');
            this.showToast('Success', 'Service Request submitted successfully', 'success');
            this.resetForm();
            this.minimizeUtilityBar();
            alert("end of flow");
        })
        .catch(error => {
            console.error('Error creating Service Request:', error);
            // this.showToast('Error', 'Error creating Service Request', 'error'); 
        });
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }

    resetForm() {
        this.serviceRequestType = '';
        this.subType = '';
        this.policyId = '';
        this.priority = '';
        this.details = '';

        // Reset lightning-combobox and lightning-textarea components
        this.template.querySelectorAll('lightning-combobox, lightning-textarea').forEach(element => {
            element.value = '';
        });

        // Reset lightning-record-picker
        const policyPicker = this.template.querySelector('lightning-record-picker');
        if (policyPicker) {
            policyPicker.reset();
        }
    }

    minimizeUtilityBar() {
        publish(this.messageContext, MINIMIZEUTILITYITEM, {});
    }
}