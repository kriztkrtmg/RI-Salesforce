import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import quoteRushVisibility from "@salesforce/customPermission/RNG_Quoterush_Visibility";
import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';
import RECORD_TYPE_FIELD from '@salesforce/schema/VRNA__Policy__c.RecordType.Name';
import RISK_STATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Policy_Issuing_State_picklist__c';
import DEPARTMENT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Department__c';
import NAME_FIELD from '@salesforce/schema/VRNA__Policy__c.Name';
import EXPIRATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Expiration_Date__c';
import CANCELLATION_DATE_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Cancellation_Date__c';
import DAYS_PAST_CANCELLATION_FIELD from '@salesforce/schema/VRNA__Policy__c.Days_Past_Cancellation__c';
import ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';
import { logInteraction } from 'c/ri_PolicyPipelineUtils';
import markAsLost from '@salesforce/apex/RI_PolicyPipelineExtractor.markAsLost';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const FIELDS = [
    STATUS_FIELD,
    RISK_STATE_FIELD,
    DEPARTMENT_FIELD,
    RECORD_TYPE_FIELD,
    NAME_FIELD,
    EXPIRATION_DATE_FIELD,
    CANCELLATION_DATE_FIELD,
    DAYS_PAST_CANCELLATION_FIELD
, ACCOUNT_FIELD];
const RENEWAL_STATUSES = ['Remarket CL', 'Remarket PL','Remarket Benefits','Remarket PL LOB','Remarket CL LOB'];
export default class RiPolicyLayoutNextActions extends LightningElement {
    @api recordId;
    status;
    recordType;
    riskState;
    department;
    _yesCount = 0;
    name;
    expirationDate;
    cancellationDate;
    daysPastCancellation;
    accountId;
    @track isLoading = false;

    @track modals = {
        renewalPrep: false,
        addQuote: false,
        markAsLost: false,
        exploreMarkets: false,
        submitPolicy: false
    };

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.status = getFieldValue(data, STATUS_FIELD);
            this.riskState = getFieldValue(data, RISK_STATE_FIELD);
            this.department = getFieldValue(data, DEPARTMENT_FIELD);
            this.recordType = getFieldValue(data, RECORD_TYPE_FIELD);
            this.name = getFieldValue(data, NAME_FIELD);
            this.expirationDate = getFieldValue(data, EXPIRATION_DATE_FIELD);
            this.cancellationDate = getFieldValue(data, CANCELLATION_DATE_FIELD);
            this.daysPastCancellation = getFieldValue(data, DAYS_PAST_CANCELLATION_FIELD);
            this.accountId = getFieldValue(data, ACCOUNT_FIELD);
        } else if (error) {
            this.status = undefined;
            this.riskState = undefined;
            this.department = undefined;
            this.recordType = undefined;
            this.cancellationDate = undefined;
            this.daysPastCancellation = undefined;
            this.accountId = undefined;
        }
    }

    get isRenewalRecord(){
        return RENEWAL_STATUSES.includes(this.recordType);
    }

    get isWrittenRecord() {
        return this.recordType && this.recordType.includes('Written');
    }

    get isWithinCancellationWindow() {
        if (this.daysPastCancellation === null || this.daysPastCancellation === undefined) {
            return false;
        }
        return Number(this.daysPastCancellation) <= 15;
    }

    get actions() {
        const startQuoting = { label: 'Start Quoting', eventName: 'exploremarkets' };
        const addQuote = { label: 'Add a Quote / Proposal', eventName: 'addquote' };
        const isRemarketRecord =
            this.recordType && this.recordType.toLowerCase().includes('remarket');

        // Special behavior for Written record types:
        // Show ONLY Start Quoting and Add a Quote / Proposal when:
        // - Status = Pending Cancellation, OR
        // - Status = Cancelled AND within 15 days of cancellation date.
        if (this.isWrittenRecord) {
            const isPendingCancellation = this.status === 'Pending Cancellation';
            const isCancelledInWindow =
                this.status === 'Cancelled' && this.isWithinCancellationWindow;

            if (isPendingCancellation || isCancelledInWindow) {
                return [startQuoting, addQuote].map(action => ({
                    ...action,
                    variant: 'brand'
                }));
            }

            // Written policies outside these conditions: no next-action buttons
            return [];
        }

        // All possible actions for non-Written records
        let allActions = [
            { label: 'Review Renewal', eventName: 'renewalpreparation' },
            startQuoting,
            addQuote,
            { label: 'Submit Policy', eventName: 'submitpolicy' },
            { label: 'Mark as Renewed', eventName: 'renew' }
        ];

        // For Remarket record types, do not show "Submit Policy"
        if (isRemarketRecord) {
            allActions = allActions.filter(action => action.eventName !== 'submitpolicy');
        }

        // Map statuses to allowed actions
        const allowedActionsByStatus = {
            'Pre-Qualification': ['exploremarkets', 'submitpolicy','addquote'],
            'Renewal Prep': ['renewalpreparation','exploremarkets','addquote', 'renew'],
            'Policy Review': ['addquote', 'renew'],
            'Quoting': ['addquote', 'renew','submitpolicy'],
            'Proposal': ['renew','submitpolicy'],
            'Pending': ['renew','submitpolicy']
        };

        const allowed = allowedActionsByStatus[this.status] || [];

        // Filter out renew/renewalpreparation if not a renewal record
        let filteredActions = allActions;
        // Add "Mark as Lost" button only for non-Written records
        if (this.recordType && !this.recordType.includes('Written')) {
            filteredActions = [
                ...filteredActions,
                { label: 'Mark as Lost', eventName: 'markaslost' }
            ];
        }
        if (!this.isRenewalRecord) {
            filteredActions = allActions.filter(
                action => action.eventName !== 'renew' && action.eventName !== 'renewalpreparation'
            );
        }

        // Set variant for each action, but do NOT set disabled
        return filteredActions.map(action => {
            const isActive = allowed.includes(action.eventName);
            return {
                ...action,
                variant: isActive ? 'brand' : 'brand-outline' // or 'neutral'
            };
        });
    }

    handleActionClick(event) {
        const eventName = event.target.dataset.eventName;
        switch (eventName) {
            case 'renewalpreparation':
                this.modals.renewalPrep = true;
                break;
            case 'addquote':
                this.modals.addQuote = true;
                break;
            case 'renew':
                this.modals.renew = true;
                break;
            case 'markaslost':
                this.modals.markAsLost = true;
                break;
            case 'exploremarkets':
                this.modals.exploreMarkets = true;
                break;
            case 'submitpolicy':
                this.modals.submitPolicy = true;
                break;
        }
    }

    handleCloseRenewalPrepModal() {
        this.modals.renewalPrep = false;
    }
    handleCloseAddQuoteModal() {
        this.modals.addQuote = false;
    }
    handleCloseRenewModal() {
        this.modals.renew = false;
    }
    handlePolicyRenewed(event) {
        const message = event.detail?.message || 'Policy renewed successfully. Reloading page...';
        this.showToast(
            'Success',
            message,
            'success'
        );
        this.handleCloseRenewModal();
        setTimeout(() => {
            window.location.reload();
        }, 2000);
    }
    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
    }

    handleCancelMarkAsLost() {
        this.template.querySelector('[data-id="markAsLostModal"]').handleClose();
    }
    handleRenewalPrepCompleted() {
        this.handleCloseRenewalPrepModal();
    }
    handleExploreMarkets() {
        this.modals.exploreMarkets = false;
    }
    handleCloseExploreMarketsModal() {
        this.modals.exploreMarkets = false;
    }
    handleSubmitPolicy() {
        this.modals.submitPolicy = false;
    }
    handleCloseSubmitPolicyModal() {
        this.modals.submitPolicy = false;
    }

    handleQuoteOnSalesforce() {
        const quotingTool = this.template.querySelector('c-ri_quoting-tool-side-pane');
        if (quotingTool) {
            quotingTool.launchQuotingTool();
        }
        logInteraction({ actionName: 'Quote On Salesforce', description: 'Quote On Salesforce button clicked.', policyId: this.recordId });
    }

    handleQuoteViaQuoteRush() {
        const createQuoteRushLead = this.template.querySelector('c-create-quote-rush-lead');
        if (createQuoteRushLead) {
            createQuoteRushLead.invoke();
        }
        logInteraction({ actionName: 'Quote Via Quote Rush', description: 'Quote Via Quote Rush button clicked.', policyId: this.recordId });
    }

    get selectedPolicy() {
        return {
            Id: this.recordId,
            Name: this.name,
            VRNA__Expiration_Date__c: this.expirationDate,
        };
    }


    async handleMarkAsLost(event) {
        const policies = event.detail.lostPoliciesData;
        this.isLoading = true;
    
        await markAsLost({
            requestDto: policies,
        }).then(() => {
            this.isLoading = false;
            this.handleCloseMarkAsLostModal();
            this.showToast(
                'Success',
                'Policies marked as lost successfully. Reloading page...',
                'success'
            );
            setTimeout(() => {
                window.location.reload();
            }, 3000);
        }).catch((error) => {
            this.showToast(
                'Error',
                'Error marking policies as lost: ' +
                    (error?.message || error?.body?.message || 'unknown error'),
                'error'
            );
        })
        .finally(() => {
            this.isLoading = false;
        });
    }

    get isRiskStateAvailable() {
        return !!this.riskState;
    }

    get isQuoteViaQuoteRushAvailable() {
        return this.riskState === 'FL' && this.department === 'Personal' && quoteRushVisibility;
    }

    get isQuoteOnSalesforceAvailable() {
        return !!this._yesCount;
    }

    handleRaterCountFound(event) {
        event.stopPropagation();
        this._yesCount = event.detail.yesCount;
    }

    showToast(title, message, variant) {
		this.dispatchEvent(
			new ShowToastEvent({
				title,
				message,
				variant
			})
		);
	}
}
