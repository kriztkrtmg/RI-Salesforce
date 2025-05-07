import { LightningElement, api } from 'lwc';

export default class CarrierAppointmentRequestController extends LightningElement {
    @api setRequest;
    @api accountId;
    @api recordStatus;
    
    get statusIcon() {
        return this.recordStatus === 'Appointed' ? 'utility:success' : 'utility:spinner';
    }
    
    get iconClass() {
        if (this.recordStatus === 'Appointed') {
            return 'slds-m-right_x-small appointed-icon';
        } else if (this.recordStatus === 'In Progress') {
            return 'slds-m-right_x-small progress-icon';
        } else {
            return 'slds-m-right_x-small request-icon';
        }
    }
    
    handleAppointmentRequest() {
        this.dispatchEvent(new CustomEvent('setrequest' ,{
            composed: true,
            bubbles: true,
            detail: {
                accountId : this.accountId
            }
        }));
    }
}