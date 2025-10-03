import { LightningElement, api } from 'lwc';

const columns = [
    { label: 'Carrier Name', fieldName: 'Carrier_Name__c' },
    { label: 'Sub LOB', fieldName: 'Sub_LOBs__c' },
    { label: 'NB Appetite ?', fieldName: 'Rating__c' },
    { label: 'Renegade Appointed', fieldName: 'renegadeAppointed' },
    { label: 'Link', fieldName: 'Quoting_Portal_URL__c', type: 'url' , typeAttributes:{label:{fieldName: 'hyperlinkName'}, target: 'carrierWebsite'}}
]

export default class CarrierDisplayTable extends LightningElement {
    columns = columns;
    __carriersToDisplay = [];

    @api set carriersToDisplay(value) {
        let uniqueCarriers  =  this.getUniqueRows(value);
        this.__carriersToDisplay = uniqueCarriers.map(provider=>({...provider,renegadeAppointed: "Yes", hyperlinkName: "Carrier Portal"}));
    }

    get carriersToDisplay() {
        return this.__carriersToDisplay;
    }

    getUniqueRows(data) {
        const seen = new Map();
        return data.filter(obj => {
            
            const objWithoutId = {...obj};
            delete objWithoutId.Id;

            const key = JSON.stringify(Object.entries(objWithoutId).sort());
            if (seen.has(key)) {
                return false;
            }
            seen.set(key, true);
            return true;
        });
    }
}