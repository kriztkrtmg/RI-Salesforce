import { LightningElement, wire, track, api } from 'lwc';
import getAllLOBCarriers from '@salesforce/apex/RI_RNQ_CarrierDataAggregator.getAllLOBCarriers';

export default class CarrierList extends LightningElement {
    @api carriers = [];
    @track searchTerm = '';
    @track filteredCarriers = [];
    @track isLoading = false;
    @track error;

    connectedCallback() {
        this.filteredCarriers = [...this.carriers];
    }

    @wire(getAllLOBCarriers)
    wiredCarriers({ error, data }) {
        this.isLoading = true;
        if (data) {
            // Sort by carrierCode
            let sorted = [...data].sort((a, b) => a.carrierCode.localeCompare(b.carrierCode));
            this.carriers = sorted;
            this.filteredCarriers = [...sorted];
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.carriers = [];
            console.error('Error loading carriers:', error);
        }
        this.isLoading = false;
    }

    handleSearch(event) {
        this.searchTerm = event.target.value.toLowerCase();
        this.filterCarriers();
    }

    filterCarriers() {
        if (!this.searchTerm) {
            this.filteredCarriers = [...this.carriers];
            return;
        }

        this.filteredCarriers = this.carriers.filter(carrier => {
            const carrierName = carrier.carrierName?.toLowerCase() || '';
            const states = Object.values(carrier.availability || {})
                .flat()
                .join(', ')
                .toLowerCase();
            
            return carrierName.includes(this.searchTerm) || 
                   states.includes(this.searchTerm);
        });
    }

    handleViewDetails(event) {
        this.dispatchEvent(new CustomEvent('viewdetails', {
            detail: event.detail
        }));
    }
} 