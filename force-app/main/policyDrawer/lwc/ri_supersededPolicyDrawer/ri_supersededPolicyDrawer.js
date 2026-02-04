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

    @api hasNoAccess = false;
    @api errorType = ''; // '403', '404', '500' or empty for default

    @track isOpen = false;
    @track recordTypeName;
    @track followUpCollapsed = false;
    @track accessDeniedFromWire = false;
    @track wireErrorType = '';

    get showAccessRestricted() {
        // Show access restricted if explicitly set OR if wire call detected access denied
        if (this.hasNoAccess === true || this.hasNoAccess === 'true') {
            return true;
        }
        return this.accessDeniedFromWire;
    }

    get effectiveErrorType() {
        // Use the passed errorType or the one detected from wire error
        return this.errorType || this.wireErrorType || '403';
    }

    get showPolicyContent() {
        return !this.showAccessRestricted && this.policyId;
    }

    get showNormalView() {
        return !this.showAccessRestricted;
    }

    get showFollowUpContent() {
        return !this.followUpCollapsed;
    }

    get showEmptyState() {
        return !this.showPolicyContent;
    }

    @wire(getRecord, { recordId: '$policyId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.recordTypeName = getFieldValue(data, RECORD_TYPE_NAME_FIELD);
            // Reset access denied flag on successful load
            this.accessDeniedFromWire = false;
            this.wireErrorType = '';
        } else if (error) {
            // Check if this is an access/permission error
            const errorBody = error.body || {};
            const statusCode = error.status || errorBody.statusCode;
            const errorMessage = errorBody.message || '';
            
            // Detect insufficient access errors
            if (statusCode === 403 || 
                statusCode === 'INSUFFICIENT_ACCESS' ||
                errorMessage.includes('INSUFFICIENT_ACCESS') ||
                errorMessage.includes('insufficient access') ||
                errorMessage.includes('No access') ||
                statusCode === 404 || 
                errorMessage.includes('not found') ||
                errorMessage.includes('does not exist')) {
                    this.accessDeniedFromWire = true;
                    this.wireErrorType = '403';
            } else {
                // Other errors - could be server error
                this.accessDeniedFromWire = true;
                this.wireErrorType = '500';
            }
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
        this.accessDeniedFromWire = false;
        this.wireErrorType = '';
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('drawer-backdrop')) {
            this.handleClose();
        }
    }
}
