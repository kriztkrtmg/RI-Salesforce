import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import Id from '@salesforce/user/Id';
import NAME_FIELD from '@salesforce/schema/User.Name';

export default class RiActivities extends LightningElement {
    @api recordId;
    @api objectApiName;
    @track name;

    @wire(getRecord, { recordId: Id, fields: [NAME_FIELD] })
    wiredUser({ error, data }) {
        if (data) {
            this.name = data.fields.Name.value;
        } else if (error) {
            console.error('Error getting user data', JSON.stringify(error));
        }
    }

    get useCompactVersion() {
        return this.name === 'Renegade System';
    }

    get isAccount() {
        return this.objectApiName === 'Account';
    }

    get activeSections() {
        return this.isAccount ? ['uploadDocuments'] : [];
    }

}