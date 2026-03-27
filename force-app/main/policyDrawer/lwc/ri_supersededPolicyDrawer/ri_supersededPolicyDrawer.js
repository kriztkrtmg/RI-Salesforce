/**
 * @description Policy Drawer component for displaying policy details
 * @author Renegade
 * @group Renewal Pipeline
 */
import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import RECORD_TYPE_NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordType.Name';
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';

const POLICY_FIELDS = [RECORD_TYPE_NAME_FIELD, STATUS_FIELD];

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
    @api errorType = '';

    /**
     * Drawer viewing context set by the parent table:
     *   'cancelled-no-remarket' — viewing the cancelled policy itself (no remarket shell)
     *   'remarket'              — viewing the remarket shell policy (superseded_by record)
     *   ''                      — default / legacy behavior
     */
    @api drawerContext = '';

    /**
     * Pipeline follow-up context passed from the parent pipeline:
     *   'new_business'  — Policy Pipeline (Prospective record types)
     *   'cancellation'  — Cancellation Pipeline (Written record types)
     *   ''              — Renewal Pipeline (default, Remarket record types)
     */
    @api pipelineContext = '';

    /** Original cancelled policy number shown in the remarket banner */
    @api originalPolicyName = '';

    /**
     * When set, overrides policyId as the target record for the Follow Up wrapper.
     * Used by the Cancellation Pipeline to always write follow-up data to the
     * original cancelled policy regardless of which policy is displayed in the drawer.
     */
    @api followUpPolicyId = null;

    get effectiveFollowUpPolicyId() {
        return this.followUpPolicyId || this.policyId;
    }

    @track isOpen = false;
    @track recordTypeName;
    @track policyStatus;
    @track followUpCollapsed = false;
    @track paymentConfirmationCollapsed = false;
    @track accessDeniedFromWire = false;
    @track wireErrorType = '';

    get isCancelledNoRemarket() {
        return this.drawerContext === 'cancelled-no-remarket';
    }

    get isWrittenPolicy() {
        return this.recordTypeName?.startsWith('Written');
    }

    get showStageContinuityPath() {
        return !this.isWrittenPolicy;
    }

    get showAccessRestricted() {
        if (this.hasNoAccess === true || this.hasNoAccess === 'true') {
            return true;
        }
        return this.accessDeniedFromWire;
    }

    get effectiveErrorType() {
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

    get showPaymentConfirmationContent() {
        return !this.paymentConfirmationCollapsed;
    }

    get paymentConfirmationChevron() {
        return this.paymentConfirmationCollapsed ? 'utility:chevrondown' : 'utility:chevronup';
    }

    get showFollowUpSection() {
        if (this.pipelineContext === 'new_business' || this.pipelineContext === 'cancellation') {
            return true;
        }
        return !this.isCancelledNoRemarket;
    }

    /**
     * Payment confirmation: only Remarket or Written record types (not NB/cancellation-only cases).
     * Hidden entirely on Policy Pipeline (Prospective) drawer — renewal/remarket CAO flows only.
     */
    get showPaymentConfirmationSection() {
        if (this.isCancelledNoRemarket || this.pipelineContext === 'new_business') {
            return false;
        }
        return this.isRemarketPolicy || this.isWrittenPolicy;
    }

    /**
     * Show Intake Form panel when policy status is Pre-Qualification or Quoting (matches CAO page visibility rules).
     */
    get showIntakeFormPanel() {
        const status = (this.policyStatus || '').trim();
        return status === 'Pre-Qualification' || status === 'Quoting';
    }

    get showEmptyState() {
        return !this.showPolicyContent;
    }

    @wire(getRecord, { recordId: '$policyId', fields: POLICY_FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.recordTypeName = getFieldValue(data, RECORD_TYPE_NAME_FIELD);
            this.policyStatus = getFieldValue(data, STATUS_FIELD) || '';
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

    handlePolicyUpdated() {
        // Refresh stage continuity path so days-in-stage updates from cache
        const stagePath = this.template.querySelector('c-ri-_-stage-continuity-path');
        if (stagePath) {
            stagePath.refresh();
        }
        // Notify pipeline table to reload data
        this.dispatchEvent(new CustomEvent('followupupdated'));
    }

    handleToggleFollowUp() {
        this.followUpCollapsed = !this.followUpCollapsed;
    }

    handleTogglePaymentConfirmation() {
        this.paymentConfirmationCollapsed = !this.paymentConfirmationCollapsed;
    }

    handleFollowUpUpdated() {
        this.dispatchEvent(new CustomEvent('followupupdated', { bubbles: true, composed: true }));
    }

    handleClose() {
        this.isOpen = false;
        this._policyId = null;
        this.accessDeniedFromWire = false;
        this.wireErrorType = '';
        this.drawerContext = '';
        this.originalPolicyName = '';
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('drawer-backdrop')) {
            this.handleClose();
        }
    }
}
