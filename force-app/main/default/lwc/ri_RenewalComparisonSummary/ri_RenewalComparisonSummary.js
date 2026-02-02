import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import getLatestCancellationPCH from '@salesforce/apex/RI_CancellationPipelineExtractor.getLatestCancellationPCH';
import COMPARISON_SUMMARY_FIELD from '@salesforce/schema/VRNA__Policy__c.Comparison_Summary__c';
import POLICY_SUMMARY_FIELD from '@salesforce/schema/VRNA__Policy__c.Policy_Summary__c';
import CANCELLATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Cancellation_Date__c';
import CANCELLATION_REASON_FIELD from '@salesforce/schema/VRNA__Policy__c.Latest_Cancellation_Reason__c';
import CANCELLATION_TAG_FIELD from '@salesforce/schema/VRNA__Policy__c.Cancellation_Tag__c';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import POLICY_NUMBER_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Number__c';
import POLICY_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Type__c';
import BILLING_COMPANY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Billing_Company__r.Name';

const CANCELLATION_FIELDS = [
    COMPARISON_SUMMARY_FIELD,
    POLICY_SUMMARY_FIELD,
    CANCELLATION_DATE_FIELD,
    CANCELLATION_REASON_FIELD,
    CANCELLATION_TAG_FIELD,
    STATUS_FIELD,
    POLICY_NUMBER_FIELD,
    POLICY_TYPE_FIELD,
    BILLING_COMPANY_FIELD
];

export default class RI_RenewalComparisonSummary extends LightningElement {
    @api recordId;
    
    // Flag indicating if this is a cancelled policy (no remarket) - shows cancellation details
    @api isCancelledPolicy = false;
    
    @track richTextContent;
    @track policySummary;
    @track cancellationDate;
    @track cancellationReason;
    @track cancellationTag;
    @track status;
    @track policyNumber;
    @track policyType;
    @track billingCompany;
    
    // PCH (Policy Change History) details
    @track pchData = null;
    @track pchLoading = false;
    @track pchError = null;

    @wire(getRecord, { recordId: '$recordId', fields: CANCELLATION_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.richTextContent = getFieldValue(data, COMPARISON_SUMMARY_FIELD);
            this.policySummary = getFieldValue(data, POLICY_SUMMARY_FIELD);
            this.cancellationDate = getFieldValue(data, CANCELLATION_DATE_FIELD);
            this.cancellationReason = getFieldValue(data, CANCELLATION_REASON_FIELD);
            this.cancellationTag = getFieldValue(data, CANCELLATION_TAG_FIELD);
            this.status = getFieldValue(data, STATUS_FIELD);
            this.policyNumber = getFieldValue(data, POLICY_NUMBER_FIELD);
            this.policyType = getFieldValue(data, POLICY_TYPE_FIELD);
            this.billingCompany = getFieldValue(data, BILLING_COMPANY_FIELD);
            
            // Load PCH data if this is a cancelled policy
            if (this.isCancelledPolicy && this.recordId) {
                this.loadCancellationPCH();
            }
        } else if (error) {
            console.error('Error loading policy data for: ' + this.recordId, error);
        }
    }

    /**
     * Load the latest cancellation PCH for this policy
     */
    async loadCancellationPCH() {
        this.pchLoading = true;
        this.pchError = null;
        
        try {
            const result = await getLatestCancellationPCH({ policyId: this.recordId });
            
            if (result.success && result.hasPCH) {
                this.pchData = result;
            } else {
                this.pchData = null;
            }
        } catch (error) {
            console.error('Error loading cancellation PCH:', error);
            this.pchError = error?.body?.message || error?.message || 'Error loading cancellation details';
            this.pchData = null;
        } finally {
            this.pchLoading = false;
        }
    }

    get showCancellationDetails() {
        return this.isCancelledPolicy;
    }

    get showComparisonSummary() {
        return !this.isCancelledPolicy && this.richTextContent;
    }

    get formattedCancellationDate() {
        if (!this.cancellationDate) return '';
        return new Date(this.cancellationDate + 'T00:00:00').toLocaleDateString('en-US', {
            year: 'numeric',
            month: 'long',
            day: 'numeric'
        });
    }

    get hasCancellationData() {
        return this.cancellationDate || this.cancellationReason || this.policySummary || this.pchData;
    }

    // PCH-specific getters
    get hasPCH() {
        return this.pchData && this.pchData.hasPCH;
    }

    get pchCancellationReason() {
        return this.pchData?.cancellationReason || '';
    }

    get pchCancellationMethod() {
        return this.pchData?.cancellationMethod || '';
    }

    get pchCancellationType() {
        return this.pchData?.cancellationType || '';
    }

    get pchEndorsementEffectiveDate() {
        if (!this.pchData?.endorsementEffectiveDate) return '';
        return new Date(this.pchData.endorsementEffectiveDate + 'T00:00:00').toLocaleDateString('en-US', {
            year: 'numeric',
            month: 'long',
            day: 'numeric'
        });
    }

    get pchStatus() {
        return this.pchData?.status || '';
    }

    get pchAffectedPolicyType() {
        return this.pchData?.affectedPolicyType || '';
    }

    get pchPremiumAmount() {
        if (!this.pchData?.premiumAmount && this.pchData?.premiumAmount !== 0) return '';
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD'
        }).format(this.pchData.premiumAmount);
    }

    get pchCarrier() {
        return this.pchData?.carrier || '';
    }

    get pchPolicyNumber() {
        return this.pchData?.policyNumber || '';
    }

    get pchLink() {
        return this.pchData?.pchId ? `/lightning/r/VRNA__Change_Request_Endorsement__c/${this.pchData.pchId}/view` : '';
    }

    get pchName() {
        return this.pchData?.pchName || '';
    }

    // Template helper getters for conditional rendering
    get pchNotLoading() {
        return !this.pchLoading;
    }

    get noCancellationData() {
        return !this.hasCancellationData;
    }

    get noPCH() {
        return !this.hasPCH;
    }

    get noShowCancellationDetails() {
        return !this.showCancellationDetails;
    }

    get noShowComparisonSummary() {
        return !this.showComparisonSummary;
    }

    // PCH field negation helpers for template
    get noPchEndorsementEffectiveDate() {
        return !this.pchEndorsementEffectiveDate;
    }

    get noPchCancellationReason() {
        return !this.pchCancellationReason;
    }

    get noPchStatus() {
        return !this.pchStatus;
    }

    get noPchAffectedPolicyType() {
        return !this.pchAffectedPolicyType;
    }

    get noPchCancellationMethod() {
        return !this.pchCancellationMethod;
    }

    get noPchCancellationType() {
        return !this.pchCancellationType;
    }

    get noPchPremiumAmount() {
        return !this.pchPremiumAmount;
    }

    get noPchPolicyNumber() {
        return !this.pchPolicyNumber;
    }

    get noPchCarrier() {
        return !this.pchCarrier;
    }

    get noPchName() {
        return !this.pchName;
    }

    // Policy-level field negation helpers
    get noFormattedCancellationDate() {
        return !this.formattedCancellationDate;
    }

    get noCancellationReason() {
        return !this.cancellationReason;
    }

    get noStatus() {
        return !this.status;
    }

    get noCancellationTag() {
        return !this.cancellationTag;
    }

    get noPolicyNumber() {
        return !this.policyNumber;
    }

    get noBillingCompany() {
        return !this.billingCompany;
    }
} 