/**
 * @description       : Activities component for the record page
 * @author            : Sumee
 * @group             : Activities
 * @last modified on  : 11-10-2025
 * @last modified by  : Arijeet
**/
import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';

export default class RiActivities extends LightningElement {
    @api recordId;
    @api objectApiName;
    @track isPackagePolicy = false;

	@wire(getRecord, { recordId: "$policyRecordId", fields: ['VRNA__Policy__c.VRNA__Package_Type__c'] })
    wiredPolicyPackageRecord(result) {
		const { data } = result;
		if (data) {
			this.isPackagePolicy = data.fields.VRNA__Package_Type__c.value === 'Package LOB';
		}
    }

	get policyRecordId() {
		return this.isPolicy ? this.recordId : null;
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
        return this.isPolicy;
    }

    get showDocumentRequest() {
        return (this.isPolicy || this.isAccount || this.isUnderwritingSubmission) && !this.isPackagePolicy;
    }

    get showEventTab() {
        return this.isPartner;
    }
}