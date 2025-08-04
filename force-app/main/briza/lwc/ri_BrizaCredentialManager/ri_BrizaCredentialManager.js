import { LightningElement, track } from 'lwc';
import getBrokerageId from '@salesforce/apex/RI_BrizaCredentialController.getBrokerageId';
import getAvailableCarriers from '@salesforce/apex/RI_BrizaCredentialController.getAvailableCarriers';
import getCredentialKeys from '@salesforce/apex/RI_BrizaCredentialController.getCredentialKeys';
import { formatErrorMessage } from 'c/ri_BrizaUtils';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_BrizaCredentialManager extends LightningElement {

    @track brokerageId = null;
    @track availableCarriers = [];
    @track credentialKeys = {};
    @track isLoading = false;
    @track error = null;
    @track columns = [     
        { label: 'Carrier Logo', type: 'carrierIcon', typeAttributes: { carrierSlug: { fieldName: 'carrierSlug' } } },
        { label: 'Carrier Name', fieldName: 'carrierName', type: 'text' },
        { label: 'Actions', fieldName: 'actions', type: 'crudAction', typeAttributes: {
            carrierId: { fieldName: 'carrierId' },
            credentialId: { fieldName: 'credentialId' },
            brokerageId: { fieldName: 'brokerageId' },
            isCredentialAvailable: { fieldName: 'isCredentialAvailable' },
            credentialFields: { fieldName: 'credentialFields' },
            credentials: { fieldName: 'credentials' },
        } },
    ];
   
    get showErrorToast() {
        return !!(this.error && this.error.length > 0);
    }

    connectedCallback() {
        this.init();
    }

    handleChildError(event) {
        event.stopPropagation();
        this.handleError(event.detail);
    }

    handleChildCrudComplete(event) {
        event.stopPropagation();
        this.handleCrudComplete();
    }

    handleCrudComplete() {
        this.init();
    }
    
    async init() {
        try{
            this.isLoading = true;
            await this.getBrokerageId();
            await this.getCredentialKeys();
            await this.getAvailableCarriers();
        }
        catch(error){
            this.handleError(error);
        }finally{
            this.isLoading = false;
        }
    }

    async getBrokerageId() {
        try {
            this.brokerageId = await getBrokerageId();
        } catch (error) {
            console.error('Error getting brokerage ID:', error);
            throw error;
        }
    }

    async getAvailableCarriers() {
        try {
            this.availableCarriers = await getAvailableCarriers({brokerageId: this.brokerageId});
            this.availableCarriers = this.availableCarriers.map(carrier => {
                const credentialFields = this.credentialKeys[carrier.carrierSlug] || [];
                return {
                    ...carrier,
                    credentialFields: credentialFields
                };
            });
            console.log('availableCarriers', JSON.stringify(this.availableCarriers));
        } catch (error) {
            console.error('Error getting available carriers:', error);
            throw error;
        }
    }

    async getCredentialKeys() {
        try {
            this.credentialKeys = await getCredentialKeys();
        } catch (error) {
            console.error('Error getting credential keys:', error);
            throw error;
        }
    }

    setErrorWithTimeout(error, timeout = 3000) {
        this.error = error;
        if (this._errorTimeout) {
          clearTimeout(this._errorTimeout);
        }
        this._errorTimeout = setTimeout(() => {
          this.error = null;
          this._errorTimeout = null;
        }, timeout);
      }
    // Handle the error
    handleError(error) {
        const errorMessage = formatErrorMessage(error);
        console.error('Error: ', errorMessage);
        this.setErrorWithTimeout(errorMessage);
        this.showToast('Error', errorMessage, 'error');
    }
    showToast(label, message, variant) {
        const toastEvent = new ShowToastEvent({
            title: label,
            message,
            variant
        });
        toastEvent.stopPropagation();
        this.dispatchEvent(toastEvent);
      }
}