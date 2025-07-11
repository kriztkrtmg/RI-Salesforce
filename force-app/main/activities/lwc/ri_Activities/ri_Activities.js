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

    get showSMSTab() {
        return false; // !this.isTask; // TODO: remove this once SMS opt-in is checked
    }

    get showDocumentTab() {
        return !this.isTask;
    }

    get showCallTab() {
        // TODO: if call needs to be hidden based on User Permission, then add the logic here
        return true;
    }

    get showTaskTab() {
        return !this.isTask;
    }
}