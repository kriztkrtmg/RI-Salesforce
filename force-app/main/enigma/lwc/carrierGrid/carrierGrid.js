import { LightningElement, track, api } from 'lwc';
import getRaterEnabledCarriers from '@salesforce/apex/RI_EnigmaUtilityController.getRaterEnabledCarriers';

export default class CarrierGrid extends LightningElement {
    @track carriers = [];
    @track filteredCarriers = [];
    @track searchTerm = '';
    @track selectedLob = '';
    @track selectedState = '';
    @track lobOptions = [];
    @track stateOptions = [];
    @track showFilters = false;
    @api agentId;

    connectedCallback() {
        this.getCarriers();
        // Listen for carrier status update events from parent
        this.addEventListener('updatecarrierstatus', this.handleCarrierStatusUpdate.bind(this));
    }

    disconnectedCallback() {
        // Clean up event listener
        this.removeEventListener('updatecarrierstatus', this.handleCarrierStatusUpdate.bind(this));
    }

    getCarriers() {
        getRaterEnabledCarriers({ agentId: this.agentId })
            .then(result => {
                this.carriers = result;
                this.filteredCarriers = result;
                this.filteredCarriers = [...this.filteredCarriers].sort((a, b) => a.carrierCode.localeCompare(b.carrierCode));
                this.extractFilterOptions();
            })
            .catch(error => {
                console.error('Error fetching carriers:', error);
            });
    }

    handleSearch(event) {
        this.searchTerm = event.detail.searchTerm;
        this.filterCarriers();
    }

    handleToggleFilters() {
        this.showFilters = !this.showFilters;
    }

    filterCarriers() {
        let filtered = this.carriers;

        // Apply search filter
        if (this.searchTerm) {
            filtered = filtered.filter(carrier =>
                carrier.carrierName.toLowerCase().includes(this.searchTerm.toLowerCase())
            );
        }

        // Apply LOB filter
        if (this.selectedLob) {
            filtered = filtered.filter(carrier =>
                carrier.policyTypes && carrier.policyTypes.includes(this.selectedLob)
            );
        }

        // Apply State filter
        if (this.selectedState) {
            filtered = filtered.filter(carrier =>
                carrier.states && carrier.states.includes(this.selectedState)
            );
        }

        this.filteredCarriers = [...filtered].sort((a, b) => a.carrierCode.localeCompare(b.carrierCode));
    }

    extractFilterOptions() {
        const lobSet = new Set();
        const stateSet = new Set();

        this.carriers.forEach(carrier => {
            if (carrier.policyTypes) {
                carrier.policyTypes.forEach(lob => lobSet.add(lob));
            }
            if (carrier.states) {
                carrier.states.forEach(state => stateSet.add(state));
            }
        });

        this.lobOptions = [
            { label: 'All LOBs', value: '' },
            ...Array.from(lobSet).sort().map(lob => ({ label: lob, value: lob }))
        ];

        this.stateOptions = [
            { label: 'All States', value: '' },
            ...Array.from(stateSet).sort().map(state => ({ label: state, value: state }))
        ];
    }

    handleLobChange(event) {
        this.selectedLob = event.detail.value;
        this.filterCarriers();
    }

    handleStateChange(event) {
        this.selectedState = event.detail.value;
        this.filterCarriers();
    }

    get filtersLabel() {
        return this.showFilters? 'Hide Filter(s)' : 'Show Filter(s)';
    }

    handleClearFilters() {
        this.selectedLob = '';
        this.selectedState = '';
        this.searchTerm = '';
        this.filterCarriers();
        
        // Clear search bar by triggering its clear method
        const searchBar = this.template.querySelector('c-carrier-search-bar');
        if (searchBar) {
            searchBar.handleClearSearch();
        }
    }

    getSelectedCarrier(carrierCode) {
        return this.carriers.find(carrier => carrier.carrierCode === carrierCode);
    }

    handleCarrierStatusUpdate(event) {
        const { carrierCode, isLoginSet } = event.detail;
        this.updateCarrierLoginStatus(carrierCode, isLoginSet);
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