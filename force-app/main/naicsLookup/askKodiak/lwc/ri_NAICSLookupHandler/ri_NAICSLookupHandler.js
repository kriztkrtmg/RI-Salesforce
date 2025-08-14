import { LightningElement, api, track } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import ASK_KODIAK from '@salesforce/resourceUrl/AskKodiakNAICSLookup';
import updateAccountNaics from '@salesforce/apex/RI_NaicsLookupController.updateAccountNaics';
import getAskKodiakCreds from '@salesforce/apex/RI_NaicsLookupController.getAskKodiakCreds';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';

export default class RINaicsLookupHandler extends LightningElement {
    @api recordId; // Account Id
    @track searchKey = '';
    @track results = [];
    @track selectedResult = null;
    askKodiakLoaded = false;
    askKodiak;
    loading = false;
    showDropdown = false;
    blurTimeout;
    searchTimeout;

    connectedCallback() {
        Promise.all([
            loadScript(this, ASK_KODIAK),
            getAskKodiakCreds()
        ]).then(([, creds]) => {
            this.askKodiak = new window.AskKodiak(creds.apiKey, creds.apiSecret, false);
            this.askKodiakLoaded = true;
        }).catch(error => {
            console.error('Error loading AskKodiak', error);
            this.showToast('Error', 'Failed to load NAICS lookup service: ' + error.message, 'error');
        });
    }

    handleSearchKeyChange(event) {
        this.searchKey = event.target.value;
        
        // Reset selection when search changes
        if (this.selectedResult && 
            !this.searchKey.includes(this.selectedResult.code)) {
            this.selectedResult = null;
        }
        
        // Clear previous timeout
        if (this.searchTimeout) {
            clearTimeout(this.searchTimeout);
        }
        
        // If empty search, clear results
        if (!this.searchKey) {
            this.results = [];
            this.selectedResult = null;
            this.showDropdown = false;
            return;
        }
        
        // Debounce search to avoid too many API calls
        this.searchTimeout = setTimeout(() => {
            this.performSearch();
        }, 300);
    }
    
    performSearch() {
        if (!this.askKodiakLoaded) {
            this.showToast('Error', 'NAICS lookup service is not loaded yet', 'error');
            return;
        }
        
        this.loading = true;
        this.askKodiak.suggestNaicsCodes(this.searchKey, {}, (data) => {
            this.loading = false;
            this.results = (data && Array.isArray(data.hits)) ? data.hits.map(hit => ({
                code: hit.code,
                description: hit.description,
                sic: hit.sic || null,
                industry: hit.nationalIndustryTitle || null
            })) : [];
            this.showDropdown = this.results.length > 0;
        });
    }

    clearSearch() {
        if (this.searchTimeout) {
            clearTimeout(this.searchTimeout);
            this.searchTimeout = null;
        }
        this.searchKey = '';
        this.results = [];
        this.selectedResult = null;
        this.showDropdown = false;
    }

    handleOptionClick(event) {
        event.preventDefault();
        event.stopPropagation();
        
        const code = event.currentTarget.dataset.code;
        const description = event.currentTarget.dataset.description;
        const sic = event.currentTarget.dataset.sic || null;
        const industry = event.currentTarget.dataset.industry || null;
        
        this.selectedResult = { code, description, sic , industry};
        this.searchKey = `${code}: ${description}`;
        this.showDropdown = false;
        
        // Prevent blur from hiding the dropdown too early
        if (this.blurTimeout) {
            clearTimeout(this.blurTimeout);
        }
    }

    handleApply() {
        if (!this.selectedResult) return;
        
        this.loading = true;
        const request = {
            recordId: this.recordId,
            naicsCode: this.selectedResult.code,
            naicsDescription: this.selectedResult.description,
            sicCode: this.selectedResult.sic || null,
            nationalIndustryTitle: this.selectedResult.industry || null
        };
        updateAccountNaics({ "request":request })
            .then(() => {
                this.loading = false;
                this.showToast('Success', `NAICS code updated to ${this.selectedResult.code}`, 'success');
                
                // Dispatch success event
                this.dispatchEvent(new CustomEvent('success', { 
                    detail: { 
                        code: this.selectedResult.code,
                        description: this.selectedResult.description,
                        industry: this.selectedResult.industry
                    }
                }));
                getRecordNotifyChange([{recordId: this.recordId}]);
            })
            .catch(error => {
                this.loading = false;
                this.showToast('Error', 'Failed to update NAICS code: ' + error.message, 'error');
                this.dispatchEvent(new CustomEvent('error', { detail: error }));
            });
    }

    handleFocus() {
        // If we have results and a search term, show the dropdown
        if (this.searchKey && this.results && this.results.length > 0) {
            this.showDropdown = true;
        }
        
        // Cancel any pending blur timeout
        if (this.blurTimeout) {
            clearTimeout(this.blurTimeout);
        }
    }

    handleBlur() {
        // Delay hiding dropdown to allow click event to register
        this.blurTimeout = setTimeout(() => {
            this.showDropdown = false;
        }, 300);
    }

    getItemClass(result) {
        let baseClass = 'slds-listbox__option slds-listbox__option_entity slds-listbox__option_has-meta';
        if (this.selectedResult && this.selectedResult.code === result.code) {
            return baseClass + ' selected-option';
        }
        return baseClass;
    }

    get isApplyDisabled() {
        return !this.selectedResult;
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
}