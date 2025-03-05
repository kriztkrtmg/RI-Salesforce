import { LightningElement, api } from 'lwc';

const columns = [
    { label: 'Carrier Name', fieldName: 'Carrier_Name__c' },
    { label: 'Renegade Appointed', fieldName: 'renegadeAppointed' },
    { label: 'Link', fieldName: 'Quoting_Portal_URL__c', type: 'url' , typeAttributes:{label:{fieldName: 'hyperlinkName'}, target: 'carrierWebsite'}}
]

export default class CarrierDisplayTable extends LightningElement {
    columns = columns;
    __carriersToDisplay = [];

    @api set carriersToDisplay(value) {
        this.__carriersToDisplay = value.map(provider=>({...provider,renegadeAppointed:  "YES", hyperlinkName: "Carrier Portal"}));
    }

    get carriersToDisplay() {
        return this.__carriersToDisplay;
    }
}