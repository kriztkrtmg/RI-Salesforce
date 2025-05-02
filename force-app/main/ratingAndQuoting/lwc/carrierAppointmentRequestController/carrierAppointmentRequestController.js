import { LightningElement, api } from 'lwc';

export default class CarrierAppointmentRequestController extends LightningElement {
    @api setRequest;
    @api accountId;
    @api recordStatus;
    
    get statusIcon() {
        return this.recordStatus === 'Appointed' ? 'utility:success' : 'utility:clock';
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