import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getOutreachesForPolicy from '@salesforce/apex/RI_OutreachFormService.getOutreachesForPolicy';
import getProgressByOpportunityId from '@salesforce/apex/RI_ProgressService.getProgressByOpportunityId';
import createOutreach from '@salesforce/apex/RI_OutreachFormService.createOutreach';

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
    wiredOutreachResult;
    isLoading = false;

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
        this.wiredOutreachResult = result;
        const { error, data } = result;
        if (data) {
            this.outreaches = Array.isArray(data) ? data : [];
            if (this.outreaches.length > 0 && this.recordId) {
                this.loadProgress();
            }
        } else if (error) {
            console.error('Error fetching outreaches:', error);
            this.outreaches = [];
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

    get showSendOnly() {
        return !this.hasOutreaches;
    }

    get outreachCards() {
        if (!this.outreaches.length) return [];
        const o = this.outreaches[0];
        const pct = this.progress != null && this.progress.completionPercentage != null
            ? Math.round(Number(this.progress.completionPercentage))
            : 0;
        const progressBarStyle = `width: ${Math.min(100, Math.max(0, pct))}%;`;
        const status = (o.status || 'Created').trim();
        const statusLabel = status === 'SENT' ? 'Sent' : status === 'Created' ? 'Created' : status;
        const productType = (o.productType || '').trim();
        const productTypeBadges = productType ? productType.split(';').map((s) => s.trim()).filter(Boolean) : [];
        return [{
            id: o.id,
            status,
            statusLabel,
            productTypeBadges,
            sentDateLabel: this.formatSentDate(o.createdDate),
            openedLabel: status === 'SENT' ? 'Not Opened Yet' : 'Opened',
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

    getProductTypeFromPolicyType() {
        const reverseMap = {
            'Homeowners': 'HOME',
            'Personal Auto': 'AUTO',
            'Flood': 'FLOOD',
            'Wind Policies': 'WIND',
            'Personal Umbrella': 'UMBRELLA',
            'Motorcycle': 'MOTORCYCLE',
            'Renters': 'RENTER',
            'Pet Insurance': 'PET',
            'Condominium': 'CONDO',
            'Truckers': 'TRUCKING',
            'Business Owners': 'BUSINESS_OWNERS_POLICY',
            'General Liability': 'GENERAL_LIABILITY',
            'Commercial Property': 'PROPERTY',
            'Errors And Omissions': 'ERRORS_AND_OMISSIONS',
            "Worker's Compensation": 'WORKERS_COMPENSATION',
            'Commercial Cyber And Privacy Liability': 'CYBER_LIABILITY',
            'Commercial Umbrella': 'COMMERCIAL_UMBRELLA',
            'Business Automobile': 'COMMERCIAL_AUTO'
        };
        return reverseMap[this.policyType] || 'HOME';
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

    handleSendNewOutreach() {
        if (!this.accountId) {
            this.showToast('Error', 'Account ID not found', 'error');
            return;
        }
        this.isLoading = true;
        const productType = this.getProductTypeFromPolicyType();
        createOutreach({
            productType,
            insuranceType: this.department,
            policyId: this.recordId
        })
            .then(() => {
                this.showToast('Success', 'Outreach created successfully', 'success');
                this.isLoading = false;
                return refreshApex(this.wiredOutreachResult);
            })
            .then(() => {
                if (this.recordId) this.loadProgress();
            })
            .catch((error) => {
                console.error('Error creating outreach:', error);
                this.showToast('Error', error.body?.message || 'Failed to create outreach', 'error');
                this.isLoading = false;
            });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
