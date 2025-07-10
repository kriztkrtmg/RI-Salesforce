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