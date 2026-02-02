/**
 * @description Policy Drawer component for displaying policy details
 * @author Renegade
 * @group Renewal Pipeline
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import RECORD_TYPE_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordType.Name';

const POLICY_FIELDS = [RECORD_TYPE_NAME_FIELD];

export default class Ri_supersededPolicyDrawer extends LightningElement {
    @api 
    get policyId() {
        return this._policyId;
    }
    set policyId(value) {
        this._policyId = value;
        this.isOpen = !!value;
    }
    _policyId;

    // Default tab to show when drawer opens ('activities', 'policySummary', 'renewalComparison', etc.)
    @api defaultTab = '';
    
    // Flag indicating if this is a cancelled policy (no remarket) - affects UI display
    @api isCancelledPolicy = false;

    // Default tab to show when drawer opens ('activities', 'policySummary', 'renewalComparison', etc.)
    @api defaultTab = '';
    
    // Flag indicating if this is a cancelled policy (no remarket) - affects UI display
    @api isCancelledPolicy = false;

    // Default tab to show when drawer opens ('activities', 'policySummary', 'renewalComparison', etc.)
    @api defaultTab = '';
    
    // Flag indicating if this is a cancelled policy (no remarket) - affects UI display
    @api isCancelledPolicy = false;

    @track isOpen = false;
    @track recordTypeName;
    @track followUpCollapsed = false;

    get showAccessRestricted() {
        return this.hasNoAccess === true || this.hasNoAccess === 'true';
    }

    get showPolicyContent() {
        return !this.showAccessRestricted && this.policyId;
    }

    @wire(getRecord, { recordId: '$policyId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.recordTypeName = getFieldValue(data, RECORD_TYPE_NAME_FIELD);
        } else if (error) {
            console.error('Error fetching policy record type:', error);
        }
    }

    get isRemarketPolicy() {
        return this.recordTypeName && this.recordTypeName.includes('Remarket');
    }

    get followUpChevron() {
        return this.followUpCollapsed ? 'utility:chevrondown' : 'utility:chevronup';
    }

    handleToggleFollowUp() {
        this.followUpCollapsed = !this.followUpCollapsed;
    }

    handleClose() {
        this.isOpen = false;
        this._policyId = null;
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('drawer-backdrop')) {
            this.handleClose();
        }
    }
}
