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

        const sentDate = this.emailInviteInfo.sentDate;
        const relativeTimeLabel = this.formatInviteDateRelative(sentDate);
        
        const openStatus = this.emailInviteInfo.wasOpened ? 'Opened' : 'Not Opened';
        
        // If we have a valid date label, combine it with open status
        // Otherwise, just show the open status
        return relativeTimeLabel ? `${relativeTimeLabel} | ${openStatus}` : openStatus;
    }

    /**
     * Formats a sent date into a human-friendly relative time label.
     * 
     * Classification rules:
     * - Today → "Invited today"
     * - Yesterday → "Invited yesterday"
     * - 2-6 days ago → "Invited X days ago"
     * - 7-30 days ago → "Invited X weeks ago" (rounded down)
     * - 31-364 days ago → "Invited X months ago" (rounded down)
     * - >= 365 days ago → "Invited X years ago" (rounded down)
     * - Future dates → "Invited in the future" (edge case)
     * - Invalid/null dates → returns empty string
     * 
     * @param {string} dateTimeString - ISO date string from Salesforce
     * @returns {string} Formatted relative time label or empty string
     */
    formatInviteDateRelative(dateTimeString) {
        // Handle missing or null dates
        if (!dateTimeString) {
            return '';
        }

        try {
            const sentDate = new Date(dateTimeString);
            
            // Validate date
            if (isNaN(sentDate.getTime())) {
                return '';
            }

            // Normalize dates to midnight (local time) to avoid time-of-day issues
            const today = this.normalizeToMidnight(new Date());
            const sentDateNormalized = this.normalizeToMidnight(sentDate);
            
            // Calculate difference in days
            const diffTime = today - sentDateNormalized;
            const diffDays = Math.floor(diffTime / (1000 * 60 * 60 * 24));

            // Handle future dates (edge case)
            if (diffDays < 0) {
                return 'Invited in the future';
            }

            // Classification rules
            if (diffDays === 0) {
                return 'Invited today';
            } else if (diffDays === 1) {
                return 'Invited yesterday';
            } else if (diffDays >= 2 && diffDays <= 6) {
                return `Invited ${diffDays} days ago`;
            } else if (diffDays >= 7 && diffDays <= 30) {
                // Convert to weeks (rounded down)
                const weeks = Math.floor(diffDays / 7);
                return weeks === 1 ? 'Invited 1 week ago' : `Invited ${weeks} weeks ago`;
            } else if (diffDays >= 31 && diffDays < 365) {
                // For dates 31-364 days ago, use months (rounded down)
                const months = Math.floor(diffDays / 30);
                return months === 1 ? 'Invited 1 month ago' : `Invited ${months} months ago`;
            } else {
                // For dates >= 365 days ago, use years (rounded down)
                const years = Math.floor(diffDays / 365);
                return years === 1 ? 'Invited 1 year ago' : `Invited ${years} years ago`;
            }
        } catch (error) {
            console.error('Error formatting invite date:', error);
            return '';
        }
    }

    /**
     * Normalizes a date to midnight in local timezone.
     * This ensures consistent day calculations regardless of time-of-day.
     * 
     * @param {Date} date - Date to normalize
     * @returns {Date} Date normalized to midnight
     */
    normalizeToMidnight(date) {
        const normalized = new Date(date);
        normalized.setHours(0, 0, 0, 0);
        return normalized;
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

