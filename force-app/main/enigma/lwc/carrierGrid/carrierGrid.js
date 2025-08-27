import { LightningElement, track, api } from 'lwc';
import getRaterEnabledCarriers from '@salesforce/apex/RI_EnigmaUtilityController.getRaterEnabledCarriers';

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
                this.filteredCarriers = [...this.filteredCarriers].sort((a, b) => a.carrierCode.localeCompare(b.carrierCode));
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
        this.filteredCarriers = [...this.filteredCarriers].sort((a, b) => a.carrierCode.localeCompare(b.carrierCode));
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
    
    // Update specific carrier's login status in memory; used for immediate UI updates
    @api
    updateCarrierLoginStatus(carrierCode, isLoginSet) {
        console.log(`Updating carrier ${carrierCode} login status to: ${isLoginSet}`);
        
        // Update carriers array with new object to force reactivity
        const carrierIndex = this.carriers.findIndex(carrier => carrier.carrierCode === carrierCode);
        if (carrierIndex !== -1) {
            this.carriers = [
                ...this.carriers.slice(0, carrierIndex),
                { ...this.carriers[carrierIndex], atLeastOneCredentialRecordSaved: isLoginSet },
                ...this.carriers.slice(carrierIndex + 1)
            ];
        }
        
        // Update filtered carriers array with new object to force reactivity
        const filteredIndex = this.filteredCarriers.findIndex(carrier => carrier.carrierCode === carrierCode);
        if (filteredIndex !== -1) {
            this.filteredCarriers = [
                ...this.filteredCarriers.slice(0, filteredIndex),
                { ...this.filteredCarriers[filteredIndex], atLeastOneCredentialRecordSaved: isLoginSet },
                ...this.filteredCarriers.slice(filteredIndex + 1)
            ];
        }
        
        console.log('Carrier arrays updated, should trigger reactivity');
    }

} 