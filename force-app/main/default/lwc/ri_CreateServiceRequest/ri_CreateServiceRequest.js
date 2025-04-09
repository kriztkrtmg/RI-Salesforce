import createServiceRequest from '@salesforce/apex/RI_ServiceRequestController.createServiceRequest';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { EnclosingUtilityId, minimize } from 'lightning/platformUtilityBarApi';
import { LightningElement, track, wire } from 'lwc';
export default class Ri_CreateServiceRequest extends LightningElement {
    @track serviceRequestType = '';
    @track subType = '';
    @track details = '';
    @track policyId = '';
    @track policyName = '';
    @track serviceRequestTypeOptions = [];
    @track isLoading = false;

    @wire(EnclosingUtilityId) utilityId;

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
        ],
        'Change Request': [
            { label: 'Update Address', value: 'Update Address' },
            { label: 'Update Coverage / Deductible', value: 'Update Coverage / Deductible' }
        ],
        'Renewals Related': [
            { label: 'Request Renewal Quote', value: 'Request Renewal Quote' },
            { label: 'Current Renewal Status', value: 'Current Renewal Status' },
            { label: 'Changes to Renewal Terms', value: 'Changes to Renewal Terms' }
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
        { label: 'Claim', value: 'Claim' },
        { label: 'Policy Payment Inquiry', value: 'Policy Payment Inquiry' },
        { label: 'ID Cards / Proof of Insurance', value: 'ID Cards / Proof of Insurance'},
        { label: 'New Policy Inquiry', value: 'New Policy Inquiry'},
        { label: 'General Inquiry', value: 'General Inquiry'},
        { label: 'Inspection Related', value: 'Inspection Related'},
        { label: 'Renewals Related', value: 'Renewals Related'}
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

    handleDetailsChange(event) {
        this.details = event.target.value;
    }

    handleSubmitServiceRequest() {

        if(this.serviceRequestType == ''){
            this.showToast('Incomplete Request', 'Please select a Service Request Type', 'warning');
            return;
        }

        if (this.policyId == null || this.policyId == '' ){
            this.showToast('Incomplete Request', 'Please select a related Policy', 'warning');
            return;
        }

        if (this.details == '' || this.details.startsWith('Enter the details of your request here')){
            this.showToast('Incomplete Request', 'Please enter the details of your request', 'warning');
            return;        
        }
        this.isLoading = true;

        createServiceRequest({ 
            serviceRequest: {
                serviceRequestType: this.serviceRequestType,
                subType: this.subType,
                details: this.details,
                policyId: this.policyId
            }
        })
        .then(() => {
            console.log('Service Request created successfully');
            this.showToast('Success', 'Service Request submitted successfully', 'success');
            this.resetForm();
            this.handleMinimize();
        })
        .catch(error => {
            console.error('Error creating Service Request:', error);
            this.showToast('Error', 'Error creating Service Request', 'error'); 
        }).finally(() => {
            this.isLoading = false;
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
        this.details = '';
        this.template.querySelectorAll('lightning-combobox, lightning-textarea').forEach(element => {
            element.value = '';
        });

        const policyPicker = this.template.querySelector('lightning-record-picker');
        if (policyPicker) {
            policyPicker.clearSelection();
        }
    }

    @wire(EnclosingUtilityId) utilityId;

    async handleMinimize() {
        try {
            if (!this.utilityId) {
                return;
            }
            const isMinimized = await minimize(this.utilityId);
        }
        catch (error) {
            console.error('Error minimizing the Utility:', error);
        }
    }
}