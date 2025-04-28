import { LightningElement, api } from 'lwc';

export default class CarrierAppointmentRequestController extends LightningElement {
    @api setAppointment;
    @api recordid;
    @api recordstatus;
} 