import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getCustomerPortalInviteInfo from '@salesforce/apex/RI_CustomerPortalInviteController.getCustomerPortalInviteInfo';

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
    isLoading = false;
    showFlowModal = false;
    flowInputVariables = [];

    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = getFieldValue(data, ACCOUNT_FIELD);
            this.updateFlowInputVariables();
        } else if (error) {
            console.error('Error fetching policy:', error);
        }
    }

    @wire(getRecord, { recordId: '$accountId', fields: ACCOUNT_FIELDS })
    wiredAccount({ error, data }) {
        if (data) {
            this.accountRecord = data;
        } else if (error) {
            console.error('Error fetching account:', error);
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

    updateFlowInputVariables() {
        if (this.accountId) {
            this.flowInputVariables = [
                {
                    name: 'recordId',
                    type: 'String',
                    value: this.accountId
                }
            ];
        }
    }

    get inviteStatus() {
        if (!this.emailInviteInfo || !this.emailInviteInfo.wasSent) {
            return null;
        }

        const sentDate = this.emailInviteInfo.sentDate ? 
            this.formatDate(this.emailInviteInfo.sentDate) : '';
        
        const openStatus = this.emailInviteInfo.wasOpened ? 'Opened' : 'Not Opened';
        
        // Format: "Invited on Dec 12, 2025 | Not Opened"
        return sentDate ? `Invited on ${sentDate} | ${openStatus}` : openStatus;
    }

    formatDate(dateTimeString) {
        if (!dateTimeString) return '';
        
        const date = new Date(dateTimeString);
        const month = date.toLocaleString('en-US', { month: 'short' });
        const day = date.getDate();
        const year = date.getFullYear();
        
        return `${month} ${day}, ${year}`;
    }

    get buttonText() {
        if (this.isLoading) {
            return 'Sending...';
        }
        
        const linkSent = this.accountRecord ? 
            getFieldValue(this.accountRecord, IS_INSURED_APP_LINK_SENT_FIELD) : false;
        
        return linkSent ? 'Send Link Again' : 'Send Invite Link';
    }

    handleSendLink() {
        if (!this.accountId) {
            this.showToast('Error', 'Account ID not found', 'error');
            return;
        }

        this.isLoading = true;
        this.showFlowModal = true;
    }

    handleCloseModal() {
        this.showFlowModal = false;
        this.isLoading = false;
    }

    handleFlowStatusChange(event) {
        
        if (event.detail.status === 'STARTED') {
            this.isLoading = false;
        } else if (event.detail.status === 'FINISHED' || event.detail.status === 'FINISHED_SCREEN') {
            this.isLoading = true;
            this.showFlowModal = false;
            this.isLoading = false;
            refreshApex(this.accountRecord);
            refreshApex(this.wiredEmailInfoResult);
            this.showToast('Success', 'Invite link sent successfully', 'success');
        } else if (event.detail.status === 'ERROR') {
            this.isLoading = false;
            this.showToast('Error', 'Failed to send invite link', 'error');
        }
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

