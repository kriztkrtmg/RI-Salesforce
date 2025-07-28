import { LightningElement, track, api } from 'lwc';
import getRaterEnabledCarriers from '@salesforce/apex/RI_EnigmaController.getRaterEnabledCarriers';

export default class CarrierGrid extends LightningElement {
    @track carriers = [];
    @track filteredCarriers = [];
    @track searchTerm = '';
    @api agentId;

    connectedCallback() {
        this.getCarriers();
    }

    getCarriers() {
        getRaterEnabledCarriers({ agentId: this.agentId })
            .then(result => {
                this.carriers = result;
                this.filteredCarriers = result;
            })
            .catch(error => {
                console.error('Error fetching carriers:', error);
            });
    }

    handleSearch(event) {
        this.searchTerm = event.detail.searchTerm;
        this.filterCarriers();
    }

    filterCarriers() {
        if (!this.searchTerm) {
            this.filteredCarriers = this.carriers;
        } else {
            this.filteredCarriers = this.carriers.filter(carrier =>
                carrier.carrierName.toLowerCase().includes(this.searchTerm.toLowerCase())
            );
        }
    }

    getSelectedCarrier(carrierCode) {
        return this.carriers.find(carrier => carrier.carrierCode === carrierCode);
    }

    handleLogin(event) {
        const carrierCode = event.detail.carrierCode;
        const isLoginSet = event.detail.loginSet;
        
        // Dispatch event to parent component to show the login container
        this.dispatchEvent(new CustomEvent('showlogincontainer', {
            detail: {
                agentId: this.agentId,
                selectedCarrier: this.getSelectedCarrier(carrierCode),
                isLoginSet: isLoginSet
            }
        }));
    }
} 