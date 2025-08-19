import { LightningElement, api, track, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import getProposals from '@salesforce/apex/RI_QuickProposal.getProposals';

// Schema imports
import UNDERWRITING_SUBMISSION_STATUS_FIELD from '@salesforce/schema/Underwriting_Submission__c.Status__c';
import UNDERWRITING_SUBMISSION_POLICY_FIELD from '@salesforce/schema/Underwriting_Submission__c.Policy__c';

export default class RiUnderwriterQuoteTable extends LightningElement {
    @api recordId; // This will be the Underwriting Submission record ID from the page
    @api showRowActions = false;

    @track proposals = [];
    @track errorMessage;
    @track isLoading = false;
    @track underwritingSubmissionStatus;
    @track associatedPolicyId;
    _wireResult;
    _underwritingSubmissionWireResult;

    get proposalColumns() {
        const baseColumns = [
            {
                label: 'Issuing Carrier',
                fieldName: 'IssuingCarrierUrl',
                type: 'url',
                typeAttributes: {
                    label: { fieldName: 'CarrierName' },
                    target: '_self'
                }
            },
            { 
                label: 'Premium', 
                fieldName: 'Premium__c',
                sortable: true
            },
            { 
                label: 'Term (in months)', 
                fieldName: 'Policy_Term__c',
                sortable: true
            },
            { 
                label: 'Status', 
                fieldName: 'Status__c',
                sortable: true
            },
            { 
                label: 'Comments', 
                fieldName: 'Comments__c' 
            }
        ];

        if (this.showRowActions) {
            baseColumns.push({
                type: 'action',
                typeAttributes: {
                    rowActions: [
                        { label: 'Edit', iconName: 'utility:edit', name: 'edit' },
                        { label: 'Delete', iconName: 'utility:delete', name: 'delete' }
                    ]
                }
            });
        }

        return baseColumns;
    }

    get hasProposals() {
        return this.proposals && this.proposals.length > 0;
    }

    get shouldRenderTable() {
        return this.underwritingSubmissionStatus === 'Quoting' || this.underwritingSubmissionStatus === 'Presented';
    }

    get showEmptyState() {
        return !this.associatedPolicyId;
    }

    get showNoDataState() {
        return this.associatedPolicyId && !this.hasProposals && !this.errorMessage;
    }

    // Wire to get Underwriting Submission record data
    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [UNDERWRITING_SUBMISSION_STATUS_FIELD, UNDERWRITING_SUBMISSION_POLICY_FIELD] 
    })
    wiredUnderwritingSubmission(wireResult) {
        this._underwritingSubmissionWireResult = wireResult;
        const { data, error } = wireResult;

        if (data) {
            this.underwritingSubmissionStatus = getFieldValue(data, UNDERWRITING_SUBMISSION_STATUS_FIELD);
            this.associatedPolicyId = getFieldValue(data, UNDERWRITING_SUBMISSION_POLICY_FIELD);
        } else if (error) {
            console.error('Error loading underwriting submission:', error);
            this.errorMessage = 'Error loading underwriting submission data.';
        }
    }

    // Wire to get proposals for the associated policy
    @wire(getProposals, { policyId: '$associatedPolicyId' })
    wiredProposedCarriers(wireResult) {
        this._wireResult = wireResult;
        this.isLoading = true;
        this.errorMessage = null;

        const { data, error } = wireResult;

        if (data) {
            this.proposals = data.map(record => ({
                Id: record.Id,
                IssuingCarrierUrl: `/lightning/r/${record.Carrier_Name__c}/view`,
                CarrierName: record.Carrier_Name__r ? record.Carrier_Name__r.Name : 'N/A',
                Premium__c: record.Premium__c,
                Policy_Term__c: record.Policy_Term__c,
                Status__c: record.Status__c,
                Comments__c: record.Comments__c
            }));
        } else if (error) {
            this.errorMessage = error.body?.message || 'An error occurred while loading proposals.';
            this.proposals = [];
        } else {
            this.proposals = [];
        }

        this.isLoading = false;
    }

    handleRowAction(event) {
        const { action, row } = event.detail;
        
        if (action.name === 'edit') {
            this.handleEdit(row);
        } else if (action.name === 'delete') {
            this.handleDelete(row);
        }
    }

    handleEdit(row) {
        this.dispatchEvent(new CustomEvent('edit', {
            detail: { proposal: row }
        }));
    }

    handleDelete(row) {
        this.dispatchEvent(new CustomEvent('delete', {
            detail: { proposal: row }
        }));
    }

    @api
    refresh() {
        return Promise.all([
            refreshApex(this._wireResult),
            refreshApex(this._underwritingSubmissionWireResult)
        ]);
    }
} 