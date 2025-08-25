import { LightningElement, api } from 'lwc';

export default class CarrierDetails extends LightningElement {

    _carrierDetails = [];
    _selectedCarrier = null;

    @api set selectedCarrier(value) {
        this._selectedCarrier = value;
        if (value && value.stateToPolicyTypes) {
            this._carrierDetails = Object.keys(value.stateToPolicyTypes).map(state => ({
                id: state,
                state: state,
                lobs: value.stateToPolicyTypes[state].join(', ')
            }));
        } else {
            this._carrierDetails = [];
        }
    }

    get selectedCarrier() {
        return this._selectedCarrier;
    }

    get carrierDetails() {
        return this._carrierDetails;
    }
}