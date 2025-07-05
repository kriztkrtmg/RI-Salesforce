import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { refreshApex } from "@salesforce/apex";
import getContactsOnAccount from '@salesforce/apex/RI_LinkedContactsController.getContactsOnAccount';
import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';

export default class Ri_LinkedContactsSummary extends LightningElement {
    @api recordId; // Policy Id
    accountId;
    contactRecordTypeId;
    contacts = [];
    error;
    showEditModal = false;
    editContactId;
    wiredContactsResult;

    @wire(getRecord, { recordId: '$recordId', fields: [ACCOUNT_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = data.fields.VRNA__Account__c.value;
        } else if (error) {
            this.accountId = undefined;
        }
    }

    @wire(getContactsOnAccount, { accountId: '$accountId' })
    wiredContacts(result) {
        this.wiredContactsResult = result;
        const { error, data } = result;
        if (data) {
            this.contacts = data;
            this.error = undefined;
            // Set contactRecordTypeId from the first contact (if any)
            if (data.length > 0 && data[0].RecordTypeId) {
                this.contactRecordTypeId = data[0].RecordTypeId;
            } else {
                this.contactRecordTypeId = undefined;
            }
        } else if (error) {
            this.contacts = [];
            this.error = error;
            this.contactRecordTypeId = undefined;
        }
    }

    get contactsWithLinks() {
        return (this.contacts || []).map(contact => ({
            ...contact,
            emailHref: contact.Email ? `mailto:${contact.Email}` : '',
            phoneHref: contact.Phone ? `tel:${contact.Phone}` : '',
            contactUrl: `/lightning/r/Contact/${contact.Id}/view`
        }));
    }

    get contactsCount() {
        return this.contacts && this.contacts.length > 0? `- (${this.contacts.length})` : '';
    }

    handleEditContact(event) {
        const contactId = event.currentTarget.dataset.contactId;
        this.editContactId = contactId;
        this.showEditModal = true;
    }

    handleCloseModal() {
        this.showEditModal = false;
        this.editContactId = undefined;
    }

    handleEditSuccess() {
        this.showEditModal = false;
        this.editContactId = undefined;
        refreshApex(this.wiredContactsResult);
    }

    handleNewContactClick() {
        this.editContactId = null;
        this.showEditModal = true;
    }

    get contactModalLabel() {
        return this.editContactId ? 'Edit Contact' : 'New Contact';
    }
}