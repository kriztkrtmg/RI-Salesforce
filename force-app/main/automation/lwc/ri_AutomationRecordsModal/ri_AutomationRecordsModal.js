import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Import Apex methods
import getAutomationRecords from '@salesforce/apex/RI_CommAutomationDashboardController.getAutomationRecords';
import getAutomationRecordsForValidation from '@salesforce/apex/RI_CommAutomationDashboardController.getAutomationRecordsForValidation';

export default class RI_AutomationRecordsModal extends LightningElement {
    @api showModal = false;
    @api automationId;
    @api automationName;
    @api targetObject;
    @api whereClause;
    @api recordId;
    @api targetAgencies;
    @api targetProducers;
    @api ownerId;

    @track recordsList = [];
    @track isLoadingRecords = false;

    // Computed property to determine if current automation targets VRNA__Policy__c
    get isPolicyObject() {
        // Check both targetObject and first record to determine if it's a Policy
        const isPolicyByTarget = this.targetObject === 'VRNA__Policy__c';
        return isPolicyByTarget;
    }

    // Computed property to determine if current automation targets Account
    get isAccountObject() {
        const isAccountByTarget = this.targetObject === 'Account';
        return isAccountByTarget;
    }

    // Computed property to determine if current automation targets Contact
    get isContactObject() {
        const isContactByTarget = this.targetObject === 'Contact';
        return isContactByTarget;
    }

    // Handle modal open
    async handleModalOpen() {
        if (this.showModal) {
            await this.loadRecords();
        }
    }


    // Load records based on automation ID or target object/where clause
    async loadRecords() {
        try {
            this.isLoadingRecords = true;
            this.recordsList = [];

            let records;
            if (this.automationId) {
                // Load records for existing automation
                records = await getAutomationRecords({ 
                    automationId: this.automationId, 
                    maxRecords: 200 
                });
            } else if (this.targetObject && this.whereClause && this.whereClause.trim() !== '') {
                // Load records for validation (new automation)
                // Only load if whereClause is not empty
                records = await getAutomationRecordsForValidation({ 
                    targetObject: this.targetObject, 
                    whereClause: this.whereClause,
                    maxRecords: 200,
                    targetAgencies: this.targetAgencies || null,
                    targetProducers: this.targetProducers || null,
                    ownerId: this.ownerId || null
                });
            }
            
            this.recordsList = Array.isArray(records) ? records : [];
        } catch (error) {
            this.showToast('Error', error.body?.message || 'Failed to load matching records', 'error');
            this.recordsList = [];
        } finally {
            this.isLoadingRecords = false;
        }
    }

    // Handle close modal
    handleCloseModal() {
        this.showModal = false;
        this.recordsList = [];
        this.dispatchEvent(new CustomEvent('close'));
    }

    // Show toast message
    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }

    // Watch for showModal changes
    renderedCallback() {
        if (this.showModal && !this._modalOpened) {
            this._modalOpened = true;
            // Use setTimeout to ensure the modal is fully rendered
            setTimeout(() => {
                this.handleModalOpen();
            }, 100);
        } else if (!this.showModal) {
            this._modalOpened = false;
            this.recordsList = []; // Clear records when modal closes
        }
    }


}

