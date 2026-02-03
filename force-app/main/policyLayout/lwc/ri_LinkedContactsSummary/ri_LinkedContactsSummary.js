import { LightningElement, api, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import { refreshApex } from "@salesforce/apex";
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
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
            contactUrl: `/lightning/r/Contact/${contact.Id}/view`,
            hasEmailOrPhone: !!(contact.Email || contact.Phone),
            showSeparator: !!(contact.Email && contact.Phone),
            formattedBirthdate: this.formatBirthdate(contact.Birthdate)
        }));
    }

    formatBirthdate(birthdate) {
        if (!birthdate) return '';
        const date = new Date(birthdate);
        const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        const day = date.getUTCDate();
        const month = months[date.getUTCMonth()];
        const year = date.getUTCFullYear();
        return `${day} ${month}, ${year}`;
    }

    get contactsCount() {
        return this.contacts && this.contacts.length > 0? `(${this.contacts.length})` : '';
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

    handleEditError(event) {
        const error = event.detail;
        let errorMessage = 'An error occurred while saving the contact.';
        
        // Extract error message - check detail first (specific validation message)
        if (error.detail && typeof error.detail === 'string') {
            errorMessage = error.detail;
        }
        // Fallback to errors array
        else if (error.output?.errors?.[0]?.message) {
            errorMessage = error.output.errors[0].message;
        }
        // Fallback to general message
        else if (error.message) {
            errorMessage = error.message;
        }

        // Display error toast
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Error Saving Contact',
                message: errorMessage,
                variant: 'error',
                mode: 'sticky'
            })
        );
    }

    handleNewContactClick() {
        this.editContactId = null;
        this.showEditModal = true;
    }

    @api
    openNewContactModal() {
        this.handleNewContactClick();
    }

    get contactModalLabel() {
        return this.editContactId ? 'Edit Contact' : 'New Contact';
    }
}