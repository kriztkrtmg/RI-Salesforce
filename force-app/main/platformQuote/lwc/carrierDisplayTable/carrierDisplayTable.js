import { LightningElement, api } from 'lwc';

const columns = [
    { label: 'Carrier Name', fieldName: 'carrierName' },
    { label: 'Renegade Appointed', fieldName: 'renegadeAppointed' },
    { label: 'Link', fieldName: 'carrierWebsite', type: 'url' , typeAttributes:{label:{fieldName: 'hyperlinkName'}, target: 'carrierWebsite'}}
]

const RENEGADE_APPOINTED = "RENEGADE_APPOINTED";

export default class CarrierDisplayTable extends LightningElement {
    columns = columns;
    __carriersToDisplay = [];

    @api set carriersToDisplay(value) {
        this.__carriersToDisplay = value.map(provider=>({...provider,renegadeAppointed: RENEGADE_APPOINTED == provider.integrationType? "YES":"NO", hyperlinkName: "Carrier Portal"}));
    }

    get carriersToDisplay() {
        return this.__carriersToDisplay;
    }
}