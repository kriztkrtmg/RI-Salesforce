import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getOutreachesForPolicy from '@salesforce/apex/RI_OutreachFormService.getOutreachesForPolicy';
import createOutreach from '@salesforce/apex/RI_OutreachFormService.createOutreach';

// Policy fields
import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';

const POLICY_FIELDS = [ACCOUNT_FIELD, POLICY_TYPE_FIELD, DEPARTMENT_FIELD];

export default class RiOutreachInvite extends LightningElement {
    @api recordId; // Policy ID
    accountId;
    policyType;
    department;
    outreaches = [];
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
            this.outreaches = data.map(outreach => {
                const status = outreach.status || 'Created';
                const statusLower = status.toLowerCase();
                return {
                    ...outreach,
                    formattedDate: this.formatDate(outreach.createdDate),
                    status: status,
                    isCompleted: statusLower === 'completed' || statusLower === 'error'
                };
            });
        } else if (error) {
            console.error('Error fetching outreaches:', error);
            this.outreaches = [];
        }
    }


    get hasOutreaches() {
        return this.outreaches && this.outreaches.length > 0;
    }

    get buttonText() {
        if (this.isLoading) {
            return 'Sending...';
        }
        return this.hasOutreaches ? 'Send Link Again' : 'Send Outreach';
    }

    formatDate(dateTimeString) {
        if (!dateTimeString) return '';
        
        const date = new Date(dateTimeString);
        const now = new Date();
        const diffTime = Math.abs(now - date);
        const diffDays = Math.floor(diffTime / (1000 * 60 * 60 * 24));
        
        if (diffDays === 0) {
            return 'today';
        } else if (diffDays === 1) {
            return '1 day ago';
        } else if (diffDays < 7) {
            return `${diffDays} days ago`;
        } else {
            const month = date.toLocaleString('en-US', { month: 'short' });
            const day = date.getDate();
            const year = date.getFullYear();
            return `${month} ${day}, ${year}`;
        }
    }

    handleCopyUrl(event) {
        const url = event.currentTarget.dataset.url;
        if (url) {
            navigator.clipboard.writeText(url)
                .then(() => {
                    this.showToast('Success', 'URL copied to clipboard', 'success');
                })
                .catch(error => {
                    console.error('Error copying URL:', error);
                    this.showToast('Error', 'Failed to copy URL', 'error');
                });
        }
    }

    handleSendNewOutreach() {
        if (!this.accountId) {
            this.showToast('Error', 'Account ID not found', 'error');
            return;
        }

        this.handleCreateOutreach();
    }


    handleCreateOutreach() {
        this.isLoading = true;

        // Get product type from policy type using reverse LOB mapping
        const productType = this.getProductTypeFromPolicyType();

        createOutreach({
            productType: productType,
            insuranceType: this.department,
            policyId: this.recordId
        })
        .then(() => {
            this.showToast('Success', 'Outreach created successfully', 'success');
            this.isLoading = false;
            // Refresh the outreach list
            return refreshApex(this.wiredOutreachResult);
        })
        .catch(error => {
            console.error('Error creating outreach:', error);
            this.showToast('Error', error.body?.message || 'Failed to create outreach', 'error');
            this.isLoading = false;
        });
    }

    getProductTypeFromPolicyType() {
        // Reverse mapping from policy type to product type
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
            'Worker\'s Compensation': 'WORKERS_COMPENSATION',
            'Commercial Cyber And Privacy Liability': 'CYBER_LIABILITY',
            'Commercial Umbrella': 'COMMERCIAL_UMBRELLA',
            'Business Automobile': 'COMMERCIAL_AUTO'
        };

        return reverseMap[this.policyType] || 'HOME';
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

