import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import STATUS_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Status__c';

const FIELDS = [STATUS_FIELD];

export default class RiPolicyLayoutNextActions extends LightningElement {
    @api recordId;
    status;

    @track modals = {
        renewalPrep: false,
        addQuote: false,
        renew: false,
        markAsLost: false,
        productOfferings: false
    };

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredPolicy({ error, data }) {
        if (data) {
            this.status = getFieldValue(data, STATUS_FIELD);
        } else if (error) {
            this.status = undefined;
        }
    }

    get actions() {
        // Map statuses to actions (labels and event names)
        const actionMap = {
            'Pre-Qualification': [
                { label: 'Explore Markets', eventName: 'exploremarkets' },
                { label: 'Submit Policy', eventName: 'submitpolicy' },
                { label: 'Add a Proposal', eventName: 'addquote' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Renewal Prep': [
                { label: 'Review Renewal', eventName: 'renewalpreparation' },
                { label: 'Add a Quote', eventName: 'addquote' },
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Policy Review': [
                { label: 'Add a Quote', eventName: 'addquote' },
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Quoting': [
                { label: 'Add a Proposal', eventName: 'addquote' },
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Proposal': [
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Pending': [
                { label: 'Mark as Renewed', eventName: 'renew' },
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Renewal': [
                { label: 'Mark as Lost', eventName: 'markaslost' },
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ],
            'Not Written (Not Sold)': [
                { label: 'Log a Cross-Sell', eventName: 'productofferings' }
            ]
        };
        return actionMap[this.status] || [];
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
            case 'productofferings':
                this.modals.productOfferings = true;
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
    handleCloseMarkAsLostModal() {
        this.modals.markAsLost = false;
    }
    handleCloseProductOfferingsModal() {
        this.modals.productOfferings = false;
    }
    handlePolicyRenewed() {
        this.handleCloseRenewModal();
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

    get selectedPolicies() {
        return [this.recordId];
    }
}
