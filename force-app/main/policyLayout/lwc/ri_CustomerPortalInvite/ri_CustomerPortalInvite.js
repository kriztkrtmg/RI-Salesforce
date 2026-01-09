import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getCustomerPortalInviteInfo from '@salesforce/apex/RI_CustomerPortalInviteController.getCustomerPortalInviteInfo';
import getContactsOnAccount from '@salesforce/apex/RI_LinkedContactsController.getContactsOnAccount';
import sendPortalLinks from '@salesforce/apex/RI_PolicyPipelineExtractor.sendPortalLinks';

// Policy fields
import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';

// Account fields for invite status
import IS_INSURED_APP_LINK_SENT_FIELD from '@salesforce/schema/Account.Is_Insured_App_Link_Sent__c';
import INSURED_APP_LINK_FIELD from '@salesforce/schema/Account.Insured_App_Link__c';

const POLICY_FIELDS = [ACCOUNT_FIELD];

const ACCOUNT_FIELDS = [
    'Account.Is_Insured_App_Link_Sent__c',
    'Account.Insured_App_Link__c'
];

export default class RiCustomerPortalInvite extends LightningElement {
    @api recordId; // Policy ID
    accountId;
    accountRecord;
    emailInviteInfo;
    wiredEmailInfoResult;
    wiredAccountResult;
    contacts = [];
    isLoading = false;
    showModal = false;

    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = getFieldValue(data, ACCOUNT_FIELD);
        } else if (error) {
            console.error('Error fetching policy:', error);
        }
    }

    @wire(getRecord, { recordId: '$accountId', fields: ACCOUNT_FIELDS })
    wiredAccount(result) {
        this.wiredAccountResult = result;
        const { error, data } = result;
        if (data) {
            this.accountRecord = data;
        } else if (error) {
            console.error('Error fetching account:', error);
        }
    }

    @wire(getContactsOnAccount, { accountId: '$accountId' })
    wiredContacts({ error, data }) {
        if (data) {
            this.contacts = data;
        } else if (error) {
            console.error('Error fetching contacts:', error);
            this.contacts = [];
        }
    }

    @wire(getCustomerPortalInviteInfo, { accountId: '$accountId' })
    wiredEmailInfo(result) {
        this.wiredEmailInfoResult = result;
        const { error, data } = result;
        if (data) {
            this.emailInviteInfo = data;
        } else if (error) {
            console.error('Error fetching email invite info:', error);
            this.emailInviteInfo = null;
        }
    }


    get portalLink() {
        return this.accountRecord ? 
            getFieldValue(this.accountRecord, INSURED_APP_LINK_FIELD) : '';
    }

    get hasPortalLink() {
        return !!this.portalLink;
    }

    get primaryContact() {
        if (!this.contacts || this.contacts.length === 0) {
            return null;
        }
        return this.contacts[0];
    }

    get contactEmail() {
        return this.primaryContact ? this.primaryContact.Email : '';
    }

    get contactInitials() {
        if (!this.contactEmail) return 'AB';
        const parts = this.contactEmail.split('@')[0].split('.');
        if (parts.length >= 2) {
            return (parts[0][0] + parts[1][0]).toUpperCase();
        }
        return this.contactEmail.substring(0, 2).toUpperCase();
    }

    get inviteStatusText() {
        if (!this.emailInviteInfo || !this.emailInviteInfo.wasSent) {
            return null;
        }

        const sentDate = this.emailInviteInfo.sentDate ? 
            this.formatDateRelative(this.emailInviteInfo.sentDate) : '';
        
        const openStatus = this.emailInviteInfo.wasOpened ? 'Opened' : 'Not Opened';
        
        return sentDate ? `Invited ${sentDate} | ${openStatus}` : openStatus;
    }

    formatDateRelative(dateTimeString) {
        if (!dateTimeString) return '';
        
        const date = new Date(dateTimeString);
        const now = new Date();
        const diffTime = Math.abs(now - date);
        const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
        
        if (diffDays === 0) {
            return 'today';
        } else if (diffDays === 1) {
            return '1 day ago';
        } else if (diffDays < 30) {
            return `${diffDays} days ago`;
        } else {
            const diffMonths = Math.floor(diffDays / 30);
            return diffMonths === 1 ? '1 month ago' : `${diffMonths} months ago`;
        }
    }

    get buttonText() {
        if (this.isLoading) {
            return 'Sending...';
        }
        
        const linkSent = this.accountRecord ? 
            getFieldValue(this.accountRecord, IS_INSURED_APP_LINK_SENT_FIELD) : false;
        
        return linkSent ? 'Send Link Again' : 'Send Invite Link';
    }

    get showInviteButton() {
        return !this.hasPortalLink;
    }

    handleOpenModal() {
        this.showModal = true;
    }

    handleCopyLink() {
        const linkInput = this.template.querySelector('.portal-link-input');
        if (linkInput) {
            linkInput.select();
            document.execCommand('copy');
            this.showToast('Success', 'Link copied to clipboard', 'success');
        }
    }

    async handleSendLink() {
        if (!this.recordId) {
            this.showToast('Error', 'Policy ID not found', 'error');
            return;
        }

        this.isLoading = true;
        
        try {
            const result = await sendPortalLinks({ policyIds: [this.recordId] });
            
            if (result.success) {
                this.showModal = false; // Close modal on success
                this.showToast('Success', 'Portal link sent successfully', 'success');
                await refreshApex(this.wiredAccountResult);
                await refreshApex(this.wiredEmailInfoResult);
            } else {
                const errorMessage = result.policyResults && result.policyResults[0] 
                    ? result.policyResults[0].reason 
                    : 'Failed to send portal link';
                this.showToast('Error', errorMessage, 'error');
            }
        } catch (error) {
            const errorMessage = error?.body?.message || error?.message || 'Unknown error';
            this.showToast('Error', 'Error sending portal link: ' + errorMessage, 'error');
            console.error('Error sending portal link:', error);
        } finally {
            this.isLoading = false;
        }
    }

    handleCloseModal() {
        this.showModal = false;
        this.isLoading = false;
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
}

