import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import currentUserId from '@salesforce/user/Id';
import getOutreachesForPolicy from '@salesforce/apex/RI_OutreachFormService.getOutreachesForPolicy';
import sendReminderEmail from '@salesforce/apex/RI_OutreachFormService.sendReminderEmail';
import getProgressByOpportunityId from '@salesforce/apex/RI_ProgressService.getProgressByOpportunityId';

import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import PRECIS_SUMMARY_LINK_FIELD from '@salesforce/schema/VRNA__Policy__c.Precis_Summary_Link__c';

const POLICY_FIELDS = [ACCOUNT_FIELD, POLICY_TYPE_FIELD, DEPARTMENT_FIELD, PRECIS_SUMMARY_LINK_FIELD];

export default class RiOutreachInvite extends LightningElement {
    @api recordId;
    accountId;
    policyType;
    department;
    outreaches = [];
    progress = null;
    _wiredOutreachesResult;
    isActivityModalOpen = false;
    isSendingReminder = false;
    precisSummaryLink = '';

    @wire(getRecord, { recordId: '$recordId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.accountId = getFieldValue(data, ACCOUNT_FIELD);
            this.policyType = getFieldValue(data, POLICY_TYPE_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD);
            this.precisSummaryLink = getFieldValue(data, PRECIS_SUMMARY_LINK_FIELD) || '';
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
                        : statusUpper === 'ERROR'
                            ? 'Error'
                            : (status && status.length)
                                ? status.charAt(0).toUpperCase() + status.slice(1).toLowerCase()
                                : status;
        const productType = (o.productType || '').trim();
        const productTypeBadges = productType ? productType.split(';').map((s) => s.trim()).filter(Boolean) : [];
        const emailDates = Array.isArray(o.emailSentDates) ? o.emailSentDates : [];
        const statusVariant =
            statusUpper === 'COMPLETED'
                ? 'completed'
                : statusUpper === 'SUBMITTED'
                    ? 'opened'
                    : statusUpper === 'SENT'
                        ? (pct > 1 ? 'inprogress' : 'sent')
                        : pct > 1
                            ? 'inprogress'
                            : 'default';
        const lastRemindedDate = emailDates.length >= 2 ? emailDates[emailDates.length - 1] : null;
        const currentStepLabel = (this.progress && this.progress.currentHeaderName && String(this.progress.currentHeaderName).trim())
            ? String(this.progress.currentHeaderName).trim()
            : '';
        const progressStepDisplay = statusUpper === 'COMPLETED'
            ? 'Next Step: Verify Detail'
            : (currentStepLabel ? `Current step: ${currentStepLabel}` : '');
        const showCurrentStepLabel = statusUpper === 'COMPLETED' || currentStepLabel.length > 0;
        const precisLink = (this.precisSummaryLink || '').trim();
        return [{
            id: o.id,
            status,
            statusLabel,
            statusVariant,
            productTypeBadges,
            sentDateLabel: this.formatSentDate(o.firstEmailSentDate || o.createdDate),
            openedLabel:
                statusUpper === 'COMPLETED' || statusUpper === 'SUBMITTED'
                    ? 'Opened'
                    : statusUpper === 'SENT'
                        ? (pct > 1 ? 'Opened' : 'Not Opened Yet')
                        : 'Not Opened Yet',
            lastRemindedLabel: this.formatLastRemindedRelative(lastRemindedDate),
            sendReminderDisabled: statusUpper !== 'SENT' || this.isSendingReminder,
            currentStepLabel,
            progressStepDisplay,
            showCurrentStepLabel,
            percentageComplete: pct,
            progressBarStyle,
            outreachUrl: o.outreachUrl || '',
            showVerifyDetail: statusUpper === 'COMPLETED' && precisLink.length > 0,
            showSendReminder: statusUpper !== 'COMPLETED'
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

    formatLastRemindedRelative(dateTimeValue) {
        if (!dateTimeValue) return 'Not Reminded Yet';
        const d = new Date(dateTimeValue);
        const now = new Date();
        const todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        const thenStart = new Date(d.getFullYear(), d.getMonth(), d.getDate());
        const diffMs = todayStart - thenStart;
        const diffDays = Math.floor(diffMs / (24 * 60 * 60 * 1000));
        if (diffDays === 0) return 'Today';
        if (diffDays === 1) return '1 day ago';
        if (diffDays > 1 && diffDays <= 31) return `${diffDays} days ago`;
        return this.formatSentDate(dateTimeValue);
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
     * Builds timeline activities for the modal from actual EmailMessage data:
     * First email = intake form sent; each later email = reminder. Then opened + submitted if applicable.
     * Newest first.
     */
    get activityTimelineItems() {
        if (!this.outreaches.length) return [];
        const o = this.outreaches[0];
        const statusUpper = (o.status || '').toUpperCase();
        const contactDisplay = (o.contactName || '').trim() || 'Customer';
        const creatorDisplay = o.createdById === currentUserId ? 'You' : (o.createdByName || 'Unknown');
        const items = [];

        const pct = this.progress != null && this.progress.completionPercentage != null
            ? Math.round(Number(this.progress.completionPercentage))
            : 0;

        const addItem = (key, iconName, iconVariant, title, description, timestamp) => {
            items.push({
                key,
                iconName,
                iconVariantClass: iconVariant === 'green' ? 'activity-icon activity-icon-green' : 'activity-icon activity-icon-grey',
                hasBar: true,
                title,
                description,
                timestamp
            });
        };

        // Build order: sent, opened, reminded, submitted — then reverse so display is bottom→top: sent at bottom, submitted at top
        const emailDates = Array.isArray(o.emailSentDates) ? o.emailSentDates : [];
        const firstDate = emailDates.length > 0 ? emailDates[0] : (o.firstEmailSentDate || o.createdDate);
        addItem('sent', 'utility:email', 'grey', `Intake form sent to ${contactDisplay}`, `${creatorDisplay} sent email to ${contactDisplay}`, this.formatActivityTimestamp(firstDate));

        // Show "customer opened the link" when flow progress exists and has a createdDate (customer started the form).
        if (this.progress != null && this.progress.createdDate != null) {
            addItem('opened', 'utility:email_open', 'grey', `${contactDisplay} opened the link`, `${contactDisplay} started filling out the form`, this.formatActivityTimestamp(this.progress.createdDate));
        }

        if (emailDates.length > 1) {
            for (let i = 1; i < emailDates.length; i++) {
                addItem(`reminder-${i}`, 'utility:reminder', 'grey', `Reminder sent to ${contactDisplay}`, `${creatorDisplay} sent email to ${contactDisplay}`, this.formatActivityTimestamp(emailDates[i]));
            }
        } else if (o.lastReminderSentDate) {
            addItem('reminder', 'utility:reminder', 'grey', `Reminder sent to ${contactDisplay}`, `${creatorDisplay} sent email to ${contactDisplay}`, this.formatActivityTimestamp(o.lastReminderSentDate));
        }

        if (statusUpper === 'COMPLETED') {
            const submittedDate = o.lastModifiedDate || o.createdDate;
            addItem('submitted', 'utility:success', 'green', `${contactDisplay} submitted intake form`, `${contactDisplay} completed the form`, this.formatActivityTimestamp(submittedDate));
        }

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

    async handleSendReminder() {
        if (!this.outreaches.length || this.isSendingReminder) return;
        const outreachId = this.outreaches[0].id;
        this.isSendingReminder = true;
        try {
            await sendReminderEmail({ outreachId });
            this.dispatchEvent(
                new ShowToastEvent({
                    variant: 'success',
                    title: 'Reminder Sent!',
                    message: 'User has been notified via email.'
                })
            );
            if (this._wiredOutreachesResult) {
                await refreshApex(this._wiredOutreachesResult);
            }
        } catch (error) {
            const message = error?.body?.message || error?.message || 'Failed to send reminder.';
            this.dispatchEvent(
                new ShowToastEvent({
                    variant: 'error',
                    title: 'Failed',
                    message
                })
            );
        } finally {
            this.isSendingReminder = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    handleVerifyDetail() {
        if ((this.precisSummaryLink || '').trim()) {
            window.open(this.precisSummaryLink.trim(), '_self');
        }
    }
}
