import { LightningElement, api, track } from 'lwc';
import createCredential from '@salesforce/apex/RI_BrizaCredentialController.createCredential';
import updateCredential from '@salesforce/apex/RI_BrizaCredentialController.updateCredential';
import deleteCredential from '@salesforce/apex/RI_BrizaCredentialController.deleteCredential';

export default class Ri_BrizaCredentialCrudApp extends LightningElement {
    @api isCredentialAvailable = false;
    @api carrierId = null;
    @api credentialId = null;
    @api brokerageId = null;

    @api credentials = {};
    @api credentialFields = [];

    @track modals = {
        createModal: false,
        updateModal: false,
        deleteModal: false
    };

    @track fields = [];
    @track values = {};
    

    handleCreateModalOpen() {
        this.modals.createModal = true;
    }
    handleCreateModalClose() {
        this.modals.createModal = false;
    }
    handleUpdateModalOpen() {
        this.modals.updateModal = true;
    }
    handleUpdateModalClose() {
        this.modals.updateModal = false;
    }
    handleDeleteModalOpen() {
        this.modals.deleteModal = true;
    }
    handleDeleteModalClose() {
        this.modals.deleteModal = false;
    }
    handleCredentialDeleteClose() {
        this.modals.deleteModal = false;
    }

    connectedCallback() {
        this.generateFields();
        this.initializeValues();
    }

    generateFields() {
        this.fields = this.credentialFields.map(fieldName => ({
            label: this.formatFieldLabel(fieldName),
            name: fieldName,
        }));
    }

    initializeValues() {
        this.credentialFields.forEach(fieldName => {
            this.values[fieldName] = this.credentials && this.credentials[fieldName] ? this.credentials[fieldName] : '';
        });
    }

    formatFieldLabel(fieldName) {
        return fieldName
            .replace(/([A-Z])/g, ' $1')
            .replace(/^./, str => str.toUpperCase())
            .trim();
    }


    async handleCreateModalSave(event) {
        this.handleCreateModalClose();
        try {
            event.stopPropagation();
            // Create the request body with the correct structure
            const requestBody = {
                underwriterId: this.carrierId,
                credentials: event.detail.values
            };
                await createCredential({
                requestBody: requestBody
            });
            this.handleCrudComplete();
        } catch (error) {
            this.handleError(error);
        } finally {
            this.handleCreateModalClose();
        }
    }


    async handleUpdateModalSave(event) {
        try {
            event.stopPropagation();            
            // Create the request body with the correct structure
            const requestBody = {
                credentials: event.detail.values
            };
            
            await updateCredential({
                brokerageId: this.brokerageId,
                credentialId: this.credentialId,
                requestBody: requestBody
            });
            this.handleCrudComplete();
        } catch (error) {
            this.handleError(error);
        } finally {
            this.handleUpdateModalClose();
        }
    }

    async handleCredentialDelete() {
        try {
            await deleteCredential({
                brokerageId: this.brokerageId,
                credentialId: this.credentialId
            });
            this.handleCrudComplete();
        } catch (error) {
            console.error('Error: ', error);
            this.handleError(error);
        } finally {
            this.handleDeleteModalClose();
        }
    }

    handleError(error) {
        // Dispatch a custom event to the parent component
        const errorEvent = new CustomEvent('error', {
            detail: error,
            bubbles: true,
            composed: true
        });
        this.dispatchEvent(errorEvent);
    }

    handleCrudComplete() {
        // Dispatch a custom event to the parent component
        const completeEvent = new CustomEvent('crudcomplete', {
            bubbles: true,
            composed: true
        });
        this.dispatchEvent(completeEvent);
    }

}
