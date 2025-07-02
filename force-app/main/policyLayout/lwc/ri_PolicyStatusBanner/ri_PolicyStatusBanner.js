import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

// Import fields (replace with actual API names)
import RISK_CATEGORY_FIELD from '@salesforce/schema/VRNA__Policy__c.Risk_Category__c';
import DAYS_UNTIL_EXPIRED_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Days_Until_Expired__c';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import STICKY_NOTES_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__r.Sticky_Notes__c';

export default class RiPolicyStatusBanner extends LightningElement {
    @api recordId;

    riskCategory;
    daysUntilExpired;
    status;
    accountStickyNote;
    policyStickyNote;

    prefixText = '';
    statusText = '';
    iconName = '';
    iconVariant = '';
    iconAssistiveText = '';
    textColorClass = '';

    @wire(getRecord, { recordId: '$recordId', fields: [RISK_CATEGORY_FIELD, DAYS_UNTIL_EXPIRED_FIELD, STATUS_FIELD, STICKY_NOTES_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this.riskCategory = getFieldValue(data, RISK_CATEGORY_FIELD);
            this.daysUntilExpired = getFieldValue(data, DAYS_UNTIL_EXPIRED_FIELD);
            this.status = getFieldValue(data, STATUS_FIELD);
            this.accountStickyNote = getFieldValue(data, STICKY_NOTES_FIELD);
            this.policyStickyNote = undefined; // TODO: Add policy sticky note
            this.setSummary();
        } else if (error) {
            this.prefixText = '';
            this.statusText = 'Unable to load policy status.';
            this.iconName = 'utility:error';
            this.iconVariant = 'error';
            this.iconAssistiveText = 'Error';
            this.textColorClass = 'slds-text-color_error';
            this.accountStickyNote = undefined;
            this.policyStickyNote = undefined;
        }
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
            this.prefixText = '';  // TODO: Add placeholder text
            this.statusText = '';
            this.iconName = '';
            this.iconVariant = '';
            this.iconAssistiveText = '';
            this.textColorClass = '';
        }
    }

    get computedTextClasses() {
        return `slds-text-heading_small slds-truncate ${this.textColorClass || ''}`;
    }
}