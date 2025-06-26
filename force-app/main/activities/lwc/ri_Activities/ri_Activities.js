import { LightningElement, api } from 'lwc';

export default class RiActivities extends LightningElement {
    @api recordId;
    @api objectApiName;

    get isAccount() {
        return this.objectApiName === 'Account';
    }

    get isTask() {
        return this.objectApiName === 'Task' || this.objectApiName === 'Event';
    }

    get activeDocumentSections() {
        return this.isAccount || this.isTask ? ['uploadDocuments'] : [];
    }
    get hideDocumentSections() {
        return this.isAccount || this.isTask;
    }

    get showSMS() {
        return !this.isTask;
    }
}