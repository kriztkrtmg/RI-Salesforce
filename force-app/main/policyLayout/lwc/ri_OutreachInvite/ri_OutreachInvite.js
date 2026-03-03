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
        const statusLabel = statusUpper === 'SENT' ? 'Sent' : statusUpper === 'CREATED' ? 'Created' : status;
        const productType = (o.productType || '').trim();
        const productTypeBadges = productType ? productType.split(';').map((s) => s.trim()).filter(Boolean) : [];
        return [{
            id: o.id,
            status,
            statusLabel,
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
