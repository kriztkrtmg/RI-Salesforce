/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 09-16-2025
 * @last modified by  : Sankalpa KC
**/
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

    get isContact() {
        return this.objectApiName === 'Contact';
    }

    get isPartner() {
        return this.objectApiName === 'Partner__c';
    }

    get activeDocumentSections() {
        return this.isAccount || this.isTask ? ['uploadDocuments'] : [];
    }
    get hideDocumentSections() {
        return !this.isPolicy && !this.isUnderwritingSubmission;
    }

    get showSMSTab() {
        return false; // !this.isTask; // TODO: remove this once SMS opt-in is checked
    }

    get showDocumentTab() {
        return this.isPolicy || this.isAccount || this.isUnderwritingSubmission;
    }

    get showCallTab() {
        return this.isAccount || this.isPolicy || this.isTask;
    }

    get showTaskTab() {
        return this.isPolicy || this.isAccount || this.isUnderwritingSubmission;
    }

    get showEmailTab() {
        return this.isAccount || this.isPolicy || this.isPartner;
    }

    get showNotesTab() {
        return !this.isPartner;
    }

    get showESignRequest() {
        return !this.isUnderwritingSubmission;
    }

    get showWaiverRequests() {
        return !this.isUnderwritingSubmission;
    }

    get showDocumentRequest() {
        return this.isPolicy || this.isAccount || this.isUnderwritingSubmission;
    }
    get showEventTab() {
        return this.isPartner;
    }
}