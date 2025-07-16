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

    get isTask() {
        return this.objectApiName === 'Task' || this.objectApiName === 'Event';
    }

    get isUnderwritingSubmission() {
        return this.objectApiName === 'Underwriting_Submission__c';
    }

    get isPolicy() {
        return this.objectApiName === 'VRNA__Policy__c';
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
        return !this.isTask && !this.isUnderwritingSubmission;
    }

    get showCallTab() {
        return !this.isUnderwritingSubmission;
    }

    get showTaskTab() {
        return !this.isTask;
    }

    get showEmailTab() {
        return !this.isUnderwritingSubmission;
    }

    get showNotesTab() {
        return true;
    }

}