import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import getHighlightedNotes from '@salesforce/apex/RI_NotesController.getHighlightedNotes';

// Import fields (replace with actual API names)
import RISK_CATEGORY_FIELD from '@salesforce/schema/VRNA__Policy__c.Risk_Category__c';
import DAYS_UNTIL_EXPIRED_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Days_Until_Expired__c';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import STICKY_NOTES_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__r.Sticky_Notes__c';
import RENEWAL_STAGE_TAG_FIELD from '@salesforce/schema/VRNA__Policy__c.Renewal_Stage__c';
import PRIOR_RISK_CATEGORY_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.Risk_Category__c';
import PRIOR_CARRIER_RISK_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.Carrier_Related_Risk__c';
import PRIOR_CLAIMS_RISK_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.Claims_Related_Risk__c';
import PRIOR_RISK_PROFILE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.Risk_Profile_Related_Risk__c';
import PRIOR_PAYMENT_RISK_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Prior_Expired_Policy__r.Payment_Related_Risk__c';
import { refreshApex } from "@salesforce/apex";
export default class RiPolicyStatusBanner extends LightningElement {
    @api recordId;

    riskCategory;
    daysUntilExpired;
    status;
    accountStickyNote;
    highlightedNotes = [];
    highlightedNotesError;

    prefixText = '';
    statusText = '';
    iconName = '';
    iconVariant = '';
    iconAssistiveText = '';
    textColorClass = '';
    renewalStageTag;
    priorRiskCategory;
    priorCarrierRisk;
    priorClaimsRisk;
    priorRiskProfile;
    priorPaymentRisk;
    wiredHighlightedNotes;

    @wire(getRecord, { recordId: '$recordId', fields: [
        RISK_CATEGORY_FIELD,
        DAYS_UNTIL_EXPIRED_FIELD,
        STATUS_FIELD,
        STICKY_NOTES_FIELD,
        RENEWAL_STAGE_TAG_FIELD,
        PRIOR_RISK_CATEGORY_FIELD,
        PRIOR_CARRIER_RISK_FIELD,
        PRIOR_CLAIMS_RISK_FIELD,
        PRIOR_RISK_PROFILE_FIELD,
        PRIOR_PAYMENT_RISK_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.riskCategory = getFieldValue(data, RISK_CATEGORY_FIELD);
            this.daysUntilExpired = getFieldValue(data, DAYS_UNTIL_EXPIRED_FIELD);
            this.status = getFieldValue(data, STATUS_FIELD);
            this.accountStickyNote = getFieldValue(data, STICKY_NOTES_FIELD);
            this.renewalStageTag = getFieldValue(data, RENEWAL_STAGE_TAG_FIELD);
            this.priorRiskCategory = getFieldValue(data, PRIOR_RISK_CATEGORY_FIELD);
            this.priorCarrierRisk = getFieldValue(data, PRIOR_CARRIER_RISK_FIELD);
            this.priorClaimsRisk = getFieldValue(data, PRIOR_CLAIMS_RISK_FIELD);
            this.priorRiskProfile = getFieldValue(data, PRIOR_RISK_PROFILE_FIELD);
            this.priorPaymentRisk = getFieldValue(data, PRIOR_PAYMENT_RISK_FIELD);
            this.setSummary();
        } else if (error) {
            this.prefixText = '';
            this.statusText = 'Unable to load policy status.';
            this.iconName = 'utility:error';
            this.iconVariant = 'error';
            this.iconAssistiveText = 'Error';
            this.textColorClass = 'slds-text-color_error';
            this.accountStickyNote = undefined;
            this.renewalStageTag = undefined;
            this.priorRiskCategory = undefined;
            this.priorCarrierRisk = undefined;
            this.priorClaimsRisk = undefined;
            this.priorRiskProfile = undefined;
            this.priorPaymentRisk = undefined;
        }
    }

    @wire(getHighlightedNotes, { recordId: '$recordId' })
    wiredHighlightedNotes(result) {
        this.wiredHighlightedNotes = result;
        const { error, data } = result;
        if (data) {
            this.highlightedNotes = data;
            this.highlightedNotesError = undefined;
        } else if (error) {
            this.highlightedNotes = [];
            this.highlightedNotesError = error;
        }
    }

    connectedCallback() {
        // Listen for refresh messages from various components
        this.messageHandler = this.handleMessage.bind(this);
        window.addEventListener('message', this.messageHandler);
    }

    disconnectedCallback() {
        // Clean up event listener
        if (this.messageHandler) {
            window.removeEventListener('message', this.messageHandler);
        }
    }

    handleMessage(event) {
        // Process messages from various components that might affect the banner
        if (event.data && event.data.source === 'ri_notes' && event.data.action === 'refreshActivities' ) {
            // Check if it's for the correct record
            if (event.data.recordId === this.recordId) {
                this.refreshBanner();
            }
        }
    }

    @api
    refreshActivities() {
        this.refreshBanner();
    }

    refreshBanner() {
        // Refresh both policy data and highlighted notes
        refreshApex(this.wiredHighlightedNotes);
        // Note: The policy data will automatically refresh via the @wire decorator
        // when the record is updated, so we don't need to manually refresh it
    }

    setSummary() {
        // Risk status (mutually exclusive)
        let riskText = '';
        let riskIcon = '';
        let riskColor = '';
        if (this.riskCategory === 'Critical') {
            riskText = 'Critical Risk';
            riskIcon = 'utility:warning';
            riskColor = 'slds-text-color_error';
        } else if (this.riskCategory === 'High') {
            riskText = 'High Risk';
            riskIcon = 'utility:warning';
            riskColor = 'slds-text-color_error';
        } else if (this.riskCategory === 'Moderate') {
            riskText = 'Medium Risk';
            riskIcon = 'utility:info';
            riskColor = 'slds-text-color_warning';
        } else if (this.riskCategory === 'Low') {
            riskText = 'Low Risk';
            riskIcon = 'utility:info';
            riskColor = 'slds-text-color_success';
        }

        // Expiry status
        let expiryText = '';
        let expiryIcon = '';
        let expiryColor = '';
        if (
            this.daysUntilExpired !== undefined &&
            this.daysUntilExpired !== null &&
            Number(this.daysUntilExpired) <= 30 &&
            (this.status === 'New' || this.status === 'Renewal')
        ) {
            if (this.daysUntilExpired > 1) {
                expiryText = 'Expiring in ' + this.daysUntilExpired + ' days';
            } else if (this.daysUntilExpired === 1) {
                expiryText = 'Expiring Tomorrow';
            } else if (this.daysUntilExpired === 0) {
                expiryText = 'Expiring Today';
            } else if (this.daysUntilExpired === -1) {
                expiryText = 'Expired Yesterday';
            } else {
                expiryText = 'Expired ' + Math.abs(this.daysUntilExpired) + ' days ago';
            }
            expiryIcon = 'utility:event';
            expiryColor = 'slds-text-color_error';
        }

        // Compose summary and color
        if (riskText && expiryText) {
            this.prefixText = 'Policy is at ';
            this.statusText = `${riskText} and ${expiryText}`;
            this.iconName = riskIcon;
            this.iconVariant = 'warning';
            this.iconAssistiveText = riskText;
            this.textColorClass = (riskColor === 'slds-text-color_error' || expiryColor === 'slds-text-color_error') ? 'slds-text-color_error' : riskColor;
        } else if (riskText) {
            this.prefixText = 'Policy is at ';
            this.statusText = `${riskText}`;
            this.iconName = riskIcon;
            this.iconVariant = riskColor.includes('error') ? 'error' : 'warning';
            this.iconAssistiveText = riskText;
            this.textColorClass = riskColor;
        } else if (expiryText) {
            this.prefixText = 'Policy is ';
            this.statusText = `${expiryText}`;
            this.iconName = expiryIcon;
            this.iconVariant = 'error';
            this.iconAssistiveText = expiryText;
            this.textColorClass = expiryColor;
        } else {
            // No alerts - show success message
            this.prefixText = 'Policy is ';
            this.statusText = 'On Track';
            this.iconName = 'utility:success';
            this.iconVariant = 'success';
            this.iconAssistiveText = 'On Track';
            this.textColorClass = ''; // Keep default text color
        }
    }

    get hasAlert() {
        // Show alert banner if there's any status text
        return this.statusText && this.statusText.length > 0;
    }

    get isOnTrack() {
        // Check if status is "On Track" (success state)
        return this.statusText === 'On Track';
    }

    get alertBannerClass() {
        // Return different banner class based on status
        return this.isOnTrack ? 'alert-banner alert-banner-success' : 'alert-banner';
    }

    get computedTextClasses() {
        return `slds-text-heading_small slds-truncate ${this.textColorClass || ''}`;
    }

    get hasHighlightedNotes() {
        return this.highlightedNotes && this.highlightedNotes.length > 0;
    }

    get showNoNotesMessage() {
        return (!this.hasHighlightedNotes
                || this.highlightedNotes.length === 0 )
                && !this.accountStickyNote;
    }

    get hasRenewalStageTag() {
        // Only show if renewalStage has a value
        return this.renewalStageTag != undefined
                    && this.renewalStageTag != ''
                    && this.renewalStageTag != null ? true : false;
    }

    get riskFlagPills() {
        // Helper to split and filter non-empty values
        const splitFlags = val => (val ? val.split(';').map(v => v.trim()).filter(Boolean) : []);
        return [
            ...splitFlags(this.priorCarrierRisk),
            ...splitFlags(this.priorClaimsRisk),
            ...splitFlags(this.priorRiskProfile),
            ...splitFlags(this.priorPaymentRisk)
        ];
    }

    get hasPills() {
        return this.hasRenewalStageTag || this.riskFlagPills.length > 0;
    }

    get renewalStageTagClass() {
        if (!this.renewalStageTag) return 'pill-base';
        switch ((this.renewalStageTag || '').toLowerCase()) {
            case 'on track':
                return 'pill-base on-track-tag';
            case 'needs attention':
                return 'pill-base needs-attention-tag';
            case 'late':
                return 'pill-base late-tag';
            default:
                return 'pill-base default-tag';
        }
    }

    get riskFlagPillsWithClass() {
        // Helper to split and filter non-empty values
        const splitFlags = val => (val ? val.split(';').map(v => v.trim()).filter(Boolean) : []);
        const allFlags = [
            ...splitFlags(this.priorCarrierRisk),
            ...splitFlags(this.priorClaimsRisk),
            ...splitFlags(this.priorRiskProfile)
        ];
        // Mapping for known risk flag values
        const flagMap = {
            'CARRIER_NON_RENEWAL': { label: 'Carrier is Non-Renewing', cssClass: 'pill-base carrier-now-renewal-tag' },
            'MULTIPLE_CLAIMS': { label: 'Has Multiple Claims', cssClass: 'pill-base multiple-claims-tag' },
            'HIGH_PREMIUM_VALUE': { label: 'High Premium Value', cssClass: 'pill-base high-premium-value-tag' },
        };
        // Premium_Increase_* picklist values were retired; the "Increased Premium Value"
        // pill will be reintroduced under VRNA-11534 driven by Renewal_Price_Increase_Pct__c.
        // Original logic preserved below as reference.
        /*
        const priceIncreaseValues = [
            'PREMIUM_INCREASE_0_TO_14',
            'PREMIUM_INCREASE_15_TO_24',
            'PREMIUM_INCREASE_GREATER_THAN_25',
            'PREMIUM_INCREASE_WITHOUT_ENDORSEMENT'
        ];
        const priorPaymentRiskFlags = splitFlags(this.priorPaymentRisk).map(f => f.toUpperCase());
        */
        let pills = allFlags
            .map(flag => (flagMap[(flag || '').toUpperCase()] ? flagMap[(flag || '').toUpperCase()] : null))
            .filter(Boolean);
        /*
        if (priorPaymentRiskFlags.some(f => priceIncreaseValues.includes(f))) {
            pills.push({ label: 'Increased Premium Value', cssClass: 'pill-base price-increase-tag' });
        }
        */
        return pills;
    }
}