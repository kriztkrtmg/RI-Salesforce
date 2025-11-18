import { LightningElement, api, track } from 'lwc';
import createCredential from '@salesforce/apex/RI_BrizaCredentialController.createCredential';
import updateCredential from '@salesforce/apex/RI_BrizaCredentialController.updateCredential';
import deleteCredential from '@salesforce/apex/RI_BrizaCredentialController.deleteCredential';

export default class Ri_BrizaCredentialCrudApp extends LightningElement {
    @api isCredentialAvailable = false;
    @api carrierId = null;
    @api carrierSlug = null;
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
        this.fields = this.credentialFields.map(fieldObj => {
            // Get the first (and only) key-value pair from the field object
            const fieldKey = Object.keys(fieldObj)[0];
            const apiName = fieldObj[fieldKey];
            
            return {
                label: fieldKey,
                name: apiName,
                required: fieldObj.Required === 'true' || fieldObj.required === true, // handle both string and boolean
                description: fieldObj.Description || fieldObj.description || ''
            };
        });
    }

    initializeValues() {
        // Use apiName as the key
        this.credentialFields.forEach(fieldObj => {
            const fieldKey = Object.keys(fieldObj)[0];
            const apiName = fieldObj[fieldKey];
            this.values[apiName] = this.credentials && this.credentials[apiName] ? this.credentials[apiName] : '';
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
                underwriterSlug: this.carrierSlug,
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
                underwriterSlug: this.carrierSlug,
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
