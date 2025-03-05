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
        let uniqueCarriers  =  this.getUniqueList(value, 'Carrier_Name__c');
        this.__carriersToDisplay = uniqueCarriers.map(provider=>({...provider,renegadeAppointed:  "YES", hyperlinkName: "Carrier Portal"})).filter(provider => provider.renegadeAppointed == "YES");
    }

    get carriersToDisplay() {
        return this.__carriersToDisplay;
    }

    getUniqueList(arr, key) {
        const uniqueMap = new Map();
        arr.forEach(item => uniqueMap.set(item[key], item));
        return Array.from(uniqueMap.values());
    }
}