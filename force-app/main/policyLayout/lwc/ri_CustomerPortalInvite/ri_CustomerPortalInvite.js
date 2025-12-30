import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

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
        if (!this.accountRecord) {
            return null;
        }

        const linkSent = getFieldValue(this.accountRecord, IS_INSURED_APP_LINK_SENT_FIELD);
        const appLink = getFieldValue(this.accountRecord, INSURED_APP_LINK_FIELD);

        if (!linkSent || !appLink) {
            return null;
        }

        // Since we don't have date/opened fields, show a generic status
        return 'Invite link has been sent';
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

        this.showFlowModal = true;
    }

    handleCloseModal() {
        this.showFlowModal = false;
        this.isLoading = false;
    }

    handleFlowStatusChange(event) {
        if (event.detail.status === 'FINISHED') {
            this.showFlowModal = false;            
            // Refresh the account data
            return refreshApex(this.accountRecord);
        } else if (event.detail.status === 'ERROR') {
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

