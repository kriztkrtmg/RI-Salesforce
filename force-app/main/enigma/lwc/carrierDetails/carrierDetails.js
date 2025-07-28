import { LightningElement, api } from 'lwc';

export default class CarrierDetails extends LightningElement {

    _carrierDetails = [];
    _selectedCarrier = null;

    connectedCallback() {
        console.log('CarrierDetails component connected');
    }

    renderedCallback() {
        console.log('CarrierDetails component rendered, _selectedCarrier:', this._selectedCarrier);
        console.log('CarrierDetails component rendered, _carrierDetails:', this._carrierDetails);
    }

    @api set selectedCarrier(value) {
        console.log('selectedCarrier setter called with:', JSON.stringify(value));
        console.log('selectedCarrier setter called with type:', typeof value);
        console.log('selectedCarrier setter called with value === null:', value === null);
        console.log('selectedCarrier setter called with value === undefined:', value === undefined);
        
        this._selectedCarrier = value;
        if (value && value.stateToPolicyTypes) {
            this._carrierDetails = Object.keys(value.stateToPolicyTypes).map(state => ({
                id: state,
                state: state,
                lobs: value.stateToPolicyTypes[state].join(', ')
            }));
            console.log('carrierDetails created:', JSON.stringify(this._carrierDetails));
        } else {
            this._carrierDetails = [];
            console.log('carrierDetails set to empty array');
        }
    }

    get selectedCarrier() {
        return this._selectedCarrier;
    }

    get carrierDetails() {
        return this._carrierDetails;
    }
}