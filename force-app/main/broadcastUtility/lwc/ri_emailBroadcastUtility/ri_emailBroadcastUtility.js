import { LightningElement, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { getObjectInfo, getPicklistValues } from "lightning/uiObjectInfoApi";

import getEmailTemplates from '@salesforce/apex/RI_EmailBroadcastController.getEmailTemplates';
import previewRecipients from '@salesforce/apex/RI_EmailBroadcastController.previewRecipients';
import sendEmailBroadcast from '@salesforce/apex/RI_EmailBroadcastController.sendEmailBroadcast';

import ACCOUNT_OBJECT from "@salesforce/schema/Account";
import POLICY_OBJECT from "@salesforce/schema/VRNA__Policy__c";
import POLICY_STATUS from "@salesforce/schema/VRNA__Policy__c.VRNA__Status__c";
import POLICY_BRANCH from "@salesforce/schema/VRNA__Policy__c.VRNA__Branch__c";

const COLUMNS = [
    { label: 'Account Name', fieldName: 'Name', type: 'text' },
    { label: 'Email', fieldName: 'VRNA__Email__c', type: 'email' },
    { label: 'Branch', fieldName: 'Branch__c', type: 'text' }
];

const DEFAULT_PAGE_SIZE = 25;
const DEFAULT_POLICY_STATUS = [];

export default class EmailBroadcastAdmin extends LightningElement {
    // Static properties
    columns = COLUMNS;
    activeSections = ['policyFilters', 'accountFilters', 'emailOptions'];
    
    // Record type IDs
    policyRecordTypeId;
    accountRecordTypeId;

    // Filter properties
    @track policyStatus = [];
    @track policyStatusOptions = [];
    @track includeCcvPolicy = false;
    @track effectiveDateFrom = null;
    @track effectiveDateTo = null;
    @track expirationDateFrom = null;
    @track expirationDateTo = null;
    
    // Account filter properties
    @track recordTypeOptions = [];
    @track selectedRecordTypes = [];
    @track branchOptions = [];
    @track selectedBranches = [];
    @track includeNonAutomatedCommunication = true;

    // Email template props
    @track emailTemplateOptions = [];
    @track selectedEmailTemplate;
    @track selectedEmailTemplateName;

    // UI control
    @track isLoading = false;
    @track showPreview = false;
    @track showSendConfirmation = false;
    @track recipients = [];
    @track recipientCount = 0;
    @track isSendDisabled = true;
    
    // Pagination
    @track pageNumber = 1;
    @track pageSize = DEFAULT_PAGE_SIZE;
    currentRecordCount = 0;
    totalRecordCount = 0;

    // Lifecycle hooks
    connectedCallback() {
        // Initialize default values
        this.policyStatus = [...DEFAULT_POLICY_STATUS];
    }

    // Wire services
    @wire(getEmailTemplates)
    wiredEmailTemplates({ error, data }) {
        if (data) {
            this.emailTemplateOptions = data.map(record => ({
                value: record.Id,
                label: record.Name
            }));
        } else if (error) {
            this.handleError('@@Error loading email templates', error);
        }
    }
    
    @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
    accountResults({ error, data }) {
        if (data) {            
            const rtInfos = data.recordTypeInfos;        
            this.recordTypeOptions = Object.values(rtInfos)
                .filter(rt => rt.available === true)
                .map(rt => ({
                    label: rt.name,
                    value: rt.recordTypeId,
                    default: rt.defaultRecordTypeMapping
                }));
        } else if (error) {
            this.handleError('@@Error loading account object info', error);
        }
    }

    @wire(getObjectInfo, { objectApiName: POLICY_OBJECT })
    policyResults({ error, data }) {
        if (data) {
            this.policyRecordTypeId = data.defaultRecordTypeId;
        } else if (error) {
            this.handleError('@@Error loading policy object info', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: "$policyRecordTypeId", fieldApiName: POLICY_BRANCH })
    policyBranchResults({ error, data }) {
        if (data) {
            this.branchOptions = data.values;
        } else if (error) {
            this.handleError('@@Error loading branch picklist', error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: "$policyRecordTypeId", fieldApiName: POLICY_STATUS })
    policyStatusResults({ error, data }) {
        if (data) {
            this.policyStatusOptions = data.values;
        } else if (error) {
            this.handleError('@@Error loading status picklist', error);
        }
    }

    // Event handlers
    handleFilterChange(event) {
        const field = event.currentTarget.dataset.field;
        this[field] = event.detail.value;
        
        // Special handling for email template
        if (field === 'selectedEmailTemplate') {
            this.selectedEmailTemplateName = this.emailTemplateOptions.find(
                option => option.value === this.selectedEmailTemplate
            )?.label;
        }
        
        this.resetPreview();
        this.checkSendButtonStatus();
    }

    handleCheckboxChange(event) {
        const field = event.currentTarget.dataset.field;
        this[field] = event.detail.checked;
        this.resetPreview();
    }

    // Button handlers
    handlePreviewRecipients() {
        this.pageNumber = 1;
        this.loadRecipients();
    }

    handleResetFilters() {
        this.policyStatus = [...DEFAULT_POLICY_STATUS];
        this.includeCcvPolicy = false;
        this.effectiveDateFrom = null;
        this.effectiveDateTo = null;
        this.expirationDateFrom = null;
        this.expirationDateTo = null;
        this.selectedRecordTypes = [];
        this.selectedBranches = [];
        this.includeNonAutomatedCommunication = false;
        this.selectedEmailTemplate = null;
        this.selectedEmailTemplateName = null;
        this.resetPreview();
        this.isSendDisabled = true;
    }

    handleSendBroadcast() {
        this.showSendConfirmation = true;
    }

    handleCancelSend() {
        this.showSendConfirmation = false;
    }

    handleConfirmSend() {
        this.isLoading = true;
        this.showSendConfirmation = false;
        
        const params = this.prepareFilterParams();
        
        sendEmailBroadcast({ 
            filterParams: params, 
            emailTemplateId: this.selectedEmailTemplate,
            batchSize: 100
        })
        .then(result => {
            this.showToast('Success', `Email broadcast sent to ${result} recipients`, 'success');
            this.resetPreview();
            this.isLoading = false;
        })
        .catch(error => {
            this.handleError('Error sending email broadcast', error);
            this.isLoading = false;
        });
    }

    // Pagination handlers
    handlePrevious() {
        if (this.pageNumber > 1) {
            this.pageNumber--;
            this.loadRecipients();
        }
    }

    handleNext() {
        if (this.hasMoreRecords) {
            this.pageNumber++;
            this.loadRecipients();
        }
    }

    // Helper methods
    loadRecipients() {
        this.isLoading = true;
        this.showPreview = true;
        
        const params = this.prepareFilterParams();
        
        previewRecipients({ 
            filterParams: params, 
            pageNumber: this.pageNumber, 
            pageSize: this.pageSize 
        })
        .then(result => {
            this.recipients = result.records;
            this.currentRecordCount = result.records.length;
            this.totalRecordCount = result.totalCount;
            this.recipientCount = result.totalCount;
            this.isLoading = false;
            this.checkSendButtonStatus();
        })
        .catch(error => {
            this.handleError('Error loading recipients', error);
            this.isLoading = false;
            this.recipients = [];
            this.recipientCount = 0;
            this.checkSendButtonStatus();
        });
    }

    prepareFilterParams() {
        return {
            policyStatus: this.policyStatus,
            ccvPolicy: this.includeCcvPolicy,
            effectiveDateFrom: this.effectiveDateFrom,
            effectiveDateTo: this.effectiveDateTo,
            expirationDateFrom: this.expirationDateFrom,
            expirationDateTo: this.expirationDateTo,
            recordType: this.selectedRecordTypes,
            branch: this.selectedBranches,
            automatedCommunication: this.includeNonAutomatedCommunication
        };
    }

    resetPreview() {
        this.showPreview = false;
        this.recipients = [];
        this.recipientCount = 0;
        this.pageNumber = 1;
    }

    checkSendButtonStatus() {
        this.isSendDisabled = !this.selectedEmailTemplate || this.recipientCount === 0;
    }

    handleError(message, error) {
        console.error(message, error);
        const errorMessage = error.body?.message || JSON.stringify(error);
        this.showToast('Error', `${message}: ${errorMessage}`, 'error');
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: title,
                message: message,
                variant: variant
            })
        );
    }

    // Computed properties
    get hasPagination() {
        return this.totalRecordCount > this.pageSize;
    }

    get isPreviousDisabled() {
        return this.pageNumber <= 1;
    }

    get isNextDisabled() {
        return this.currentRecordCount < this.pageSize || 
               (this.pageNumber * this.pageSize) >= this.totalRecordCount;
    }
    
    get hasMoreRecords() {
        return this.currentRecordCount === this.pageSize && 
               (this.pageNumber * this.pageSize) < this.totalRecordCount;
    }

    get totalPages() {
        return Math.ceil(this.totalRecordCount / this.pageSize);
    }
}