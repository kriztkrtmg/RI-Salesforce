import { LightningElement, api, track, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getProposals from '@salesforce/apex/RI_QuickProposal.getProposals';
import updateProposal from '@salesforce/apex/RI_QuickProposal.updateProposal';
import deleteProposal from '@salesforce/apex/RI_QuickProposal.deleteProposal';

// Schema imports
import UNDERWRITING_SUBMISSION_STATUS_FIELD from '@salesforce/schema/Underwriting_Submission__c.Status__c';
import UNDERWRITING_SUBMISSION_POLICY_FIELD from '@salesforce/schema/Underwriting_Submission__c.Policy__c';

export default class RI_UnderwriterQuoteTable extends LightningElement {
    @api recordId; // This will be the Underwriting Submission record ID from the page
    @api showRowActions = false;

    @track proposals = [];
    @track errorMessage;
    @track isLoading = false;
    @track underwritingSubmissionStatus;
    @track associatedPolicyId;
    @track showEditModal = false;
    @track showDeleteModal = false;
    @track selectedProposal = {};
    @track editFormData = {};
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

        // Always include row actions
        baseColumns.push({
            type: 'action',
            typeAttributes: {
                rowActions: [
                    { label: 'Edit', iconName: 'utility:edit', name: 'edit' },
                    { label: 'Delete', iconName: 'utility:delete', name: 'delete' }
                ]
            }
        });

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

    get statusOptions() {
        return [
            { label: 'Received from Carrier', value: 'Received from Carrier' },
            { label: 'Won', value: 'Won' },
            { label: 'Lost', value: 'Lost' },
            { label: 'Pending', value: 'Pending' }
        ];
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
        this.selectedProposal = row;
        this.editFormData = {
            Premium__c: row.Premium__c,
            Policy_Term__c: row.Policy_Term__c,
            Status__c: row.Status__c,
            Comments__c: row.Comments__c
        };
        this.showEditModal = true;
    }

    handleDelete(row) {
        this.selectedProposal = row;
        this.showDeleteModal = true;
    }

    closeEditModal() {
        this.showEditModal = false;
        this.selectedProposal = {};
        this.editFormData = {};
    }

    closeDeleteModal() {
        this.showDeleteModal = false;
        this.selectedProposal = {};
    }

    handleEditFormChange(event) {
        const { name, value } = event.target;
        this.editFormData[name] = value;
    }

    async saveProposal() {
        try {
            this.isLoading = true;
            
            const proposalData = {
                Id: this.selectedProposal.Id,
                Premium__c: String(this.editFormData.Premium__c || '0'),
                Policy_Term__c: String(this.editFormData.Policy_Term__c || '0'),
                Status__c: this.editFormData.Status__c || '',
                Comments__c: this.editFormData.Comments__c || ''
            };

            await updateProposal({quoteData : proposalData});
            
            this.showToast('Success', 'Proposal updated successfully', 'success');
            this.closeEditModal();
            this.refresh();
        } catch (error) {
            console.error('Error updating proposal:', error);
            this.showToast('Error', error.body?.message || 'Failed to update proposal', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async confirmDelete() {
        try {
            this.isLoading = true;
            
            await deleteProposal({ proposalId: this.selectedProposal.Id });
            
            this.showToast('Success', 'Proposal deleted successfully', 'success');
            this.closeDeleteModal();
            this.refresh();
        } catch (error) {
            console.error('Error deleting proposal:', error);
            this.showToast('Error', error.body?.message || 'Failed to delete proposal', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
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