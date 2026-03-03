import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getOutreachesForPolicy from '@salesforce/apex/RI_OutreachFormService.getOutreachesForPolicy';
import getProgressByOpportunityId from '@salesforce/apex/RI_ProgressService.getProgressByOpportunityId';

import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';

const POLICY_FIELDS = [ACCOUNT_FIELD, POLICY_TYPE_FIELD, DEPARTMENT_FIELD];

export default class RiOutreachInvite extends LightningElement {
    @api recordId;
    accountId;
    policyType;
    department;
    outreaches = [];
    progress = null;
    _wiredOutreachesResult;
    isActivityModalOpen = false;

    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = getFieldValue(data, ACCOUNT_FIELD);
            this.policyType = getFieldValue(data, POLICY_TYPE_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD);
        } else if (error) {
            console.error('Error fetching policy:', error);
        }
    }

    @wire(getOutreachesForPolicy, { policyId: '$recordId' })
    wiredOutreaches(result) {
        this._wiredOutreachesResult = result;
        const { error, data } = result;
        if (data) {
            this.outreaches = Array.isArray(data) ? data : [];
            if (this.outreaches.length > 0 && this.recordId) {
                const status = (this.outreaches[0].status || '').toUpperCase();
                if (status !== 'COMPLETED') {
                    this.loadProgress();
                }
            }
        } else if (error) {
            console.error('Error fetching outreaches:', error);
            this.outreaches = [];
        }
    }

    connectedCallback() {
        this._handleRefreshMessage = this.handleRefreshMessage.bind(this);
        window.addEventListener('message', this._handleRefreshMessage);
    }

    disconnectedCallback() {
        if (this._handleRefreshMessage) {
            window.removeEventListener('message', this._handleRefreshMessage);
        }
    }

    handleRefreshMessage(event) {
        const payload = event.data;
        if (payload && payload.source === 'ri_sendoutreach' && payload.action === 'refreshOutreachInvite' && payload.recordId === this.recordId) {
            if (this._wiredOutreachesResult) {
                refreshApex(this._wiredOutreachesResult);
            }
        }
    }

    loadProgress() {
        if (!this.recordId) return;
        getProgressByOpportunityId({ opportunityId: this.recordId })
            .then((data) => {
                this.progress = data || null;
            })
            .catch(() => {
                this.progress = null;
            });
    }

    get hasOutreaches() {
        return this.outreaches && this.outreaches.length > 0;
    }

    get outreachCards() {
        if (!this.outreaches.length) return [];
        const o = this.outreaches[0];
        const status = (o.status || 'Created').trim();
        const statusUpper = status.toUpperCase();
        const pct = statusUpper === 'COMPLETED'
            ? 100
            : (this.progress != null && this.progress.completionPercentage != null
                ? Math.round(Number(this.progress.completionPercentage))
                : 0);
        const progressBarStyle = `width: ${Math.min(100, Math.max(0, pct))}%;`;
        const statusLabel = statusUpper === 'COMPLETED'
            ? 'Completed'
            : pct > 1
                ? 'In-Progress'
                : statusUpper === 'SENT'
                    ? 'Sent'
                    : statusUpper === 'CREATED'
                        ? 'Created'
                        : status;
        const productType = (o.productType || '').trim();
        const productTypeBadges = productType ? productType.split(';').map((s) => s.trim()).filter(Boolean) : [];
        const statusVariant = statusUpper === 'COMPLETED' ? 'completed' : pct > 1 ? 'inprogress' : 'default';
        return [{
            id: o.id,
            status,
            statusLabel,
            statusVariant,
            productTypeBadges,
            sentDateLabel: this.formatSentDate(o.createdDate),
            openedLabel: statusUpper === 'SENT' ? 'Not Opened Yet' : 'Opened',
            lastRemindedLabel: '1 day ago',
            currentStepLabel: 'Contact Info',
            percentageComplete: pct,
            progressBarStyle,
            outreachUrl: o.outreachUrl || ''
        }];
    }

    formatSentDate(dateTimeString) {
        if (!dateTimeString) return '—';
        const date = new Date(dateTimeString);
        const month = date.toLocaleString('en-US', { month: 'short' });
        const day = date.getDate();
        const year = date.getFullYear();
        return `${month} ${day}, ${year}`;
    }

    handleCopyLink(event) {
        const url = event.currentTarget?.dataset?.url;
        if (url && navigator.clipboard && navigator.clipboard.writeText) {
            navigator.clipboard.writeText(url)
                .then(() => this.showToast('Success', 'Link copied to clipboard', 'success'))
                .catch(() => this.showToast('Error', 'Failed to copy link', 'error'));
        }
    }

    handleViewAllActivity(event) {
        event.preventDefault();
        this.isActivityModalOpen = true;
    }

    closeActivityModal() {
        this.isActivityModalOpen = false;
    }

    handleActivityModalDone() {
        this.closeActivityModal();
    }

    handleActivityOverlayClick(event) {
        if (event.target === event.currentTarget) {
            this.closeActivityModal();
        }
    }

    handleActivityModalClick(event) {
        event.stopPropagation();
    }

    /**
     * Builds timeline activities for the modal: intake sent, reminder, customer opened link, intake submitted (completed).
     * Newest first. Completed shows last modified date.
     */
    get activityTimelineItems() {
        if (!this.outreaches.length) return [];
        const o = this.outreaches[0];
        const statusUpper = (o.status || '').toUpperCase();
        const contactName = o.contactName || 'Customer';
        const contactDisplay = contactName.trim() || 'Customer';
        const items = [];

        const pct = this.progress != null && this.progress.completionPercentage != null
            ? Math.round(Number(this.progress.completionPercentage))
            : 0;

        const addItem = (key, iconVariant, title, description, timestamp, isLast) => {
            items.push({
                key,
                iconVariantClass: iconVariant === 'green' ? 'activity-icon activity-icon-green' : 'activity-icon activity-icon-grey',
                isSuccess: iconVariant === 'green',
                isEmail: iconVariant === 'grey',
                hasBar: !isLast,
                title,
                description,
                timestamp
            });
        };

        // 1. Intake form sent to the customer (always, createdDate)
        addItem('sent', 'grey', 'Intake form sent to the customer', `You sent email to ${contactDisplay}`, this.formatActivityTimestamp(o.createdDate), false);

        // 2. You've sent a reminder (placeholder - no reminder API)
        addItem('reminder', 'grey', "You've sent a reminder to customer", `You sent email to ${contactDisplay}`, this.formatActivityTimestamp(o.createdDate), false);

        // 3. Customer opened the link (when not "Not Opened" - e.g. in progress or completed)
        if (statusUpper === 'COMPLETED' || pct > 0) {
            const openedDate = o.lastModifiedDate || o.createdDate;
            addItem('opened', 'grey', 'Customer opened the link', `${contactDisplay} dropped-off on Contact Details`, this.formatActivityTimestamp(openedDate), false);
        }

        // 4. Intake form submitted (when completed) - show last modified date, green check
        if (statusUpper === 'COMPLETED') {
            addItem('submitted', 'green', 'Intake form submitted', `${contactDisplay} completed the Intake form`, this.formatActivityTimestamp(o.lastModifiedDate || o.createdDate), false);
        }

        // Newest first (submitted first, then opened, reminder, sent)
        const ordered = items.reverse();
        if (ordered.length > 0) ordered[ordered.length - 1].hasBar = false;
        return ordered;
    }

    formatActivityTimestamp(dateTimeValue) {
        if (!dateTimeValue) return '—';
        const d = new Date(dateTimeValue);
        const hours = d.getHours();
        const ampm = hours >= 12 ? 'pm' : 'am';
        const hour12 = hours % 12 || 12;
        const time = `${hour12}:${String(d.getMinutes()).padStart(2, '0')}${ampm}`;
        const date = `${d.getMonth() + 1}/${d.getDate()}/${String(d.getFullYear()).slice(-2)}`;
        return `${time} | ${date}`;
    }

    handleFillIntakeForm(event) {
        const url = event.currentTarget?.dataset?.url;
        if (url) {
            window.open(url, '_blank');
        }
    }

    handleSendReminder() {
        this.showToast('Info', 'Send Reminder is not yet implemented.', 'info');
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
