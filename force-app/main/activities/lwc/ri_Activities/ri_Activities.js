import { LightningElement, api } from 'lwc';

export default class RiActivities extends LightningElement {
    @api recordId;
    @api objectApiName;

    get isAccount() {
        return this.objectApiName === 'Account';
    }

    get activeSections() {
        return this.isAccount ? ['uploadDocuments'] : [];
    }
}