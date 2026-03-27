import { LightningElement, api, track } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import ASK_KODIAK from '@salesforce/resourceUrl/AskKodiakNAICSLookup';
import getAskKodiakCreds from '@salesforce/apex/RI_NaicsLookupController.getAskKodiakCreds';

export default class Ri_NaicsInput extends LightningElement {
  @api showResult = false;
  @api name = '';
  @api placeholder = '';
  @api label = '';
  @api required = false;
  @api prefilledResult = null;

  @track searchKey = '';
  @track results = [];
  @track selectedResult = null;
  askKodiakLoaded = false;
  askKodiak;
  loading = false;
  showDropdown = false;
  blurTimeout;
  searchTimeout;

  @api
  get initialValue() {
    return this._initialValue;
  }

  set initialValue(value) {
    this._initialValue = value;
    if (value && value.naicsCode) {
      this.selectedResult = value;
      this.searchKey = `${value.naicsCode}: ${value.description}`;
    }
  }

  @api
  setPrefilledResult(value) {
    if (value && value.naicsCode) {
      this.selectedResult = value;
      this.searchKey = `${value.naicsCode}: ${value.description}`;
    }
  }

  get resultOnDisplay() {
    return this.showResult && this.selectedResult;
  }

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
          !this.searchKey.includes(this.selectedResult.naicsCode)) {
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

      this.dispatchEvent(new CustomEvent('clearsearch', { name: this.name }));
  }

  handleDropdownMouseDown(event) {
      // Prevent blur on the input when clicking inside the dropdown
      event.preventDefault();
  }

  handleOptionClick(event) {
      const naicsCode = event.currentTarget.dataset.code;
      const description = event.currentTarget.dataset.description;
      const sicCode = event.currentTarget.dataset.sic || null;
      const nationalIndustryTitle = event.currentTarget.dataset.industry || null;

      this.selectedResult = { naicsCode, description, sicCode, nationalIndustryTitle };
      this.searchKey = `${naicsCode}: ${description}`;
      this.showDropdown = false;

      this.dispatchEvent(new CustomEvent('naicsselected', { name: this.name, detail: this.selectedResult }));

      if (this.blurTimeout) {
          clearTimeout(this.blurTimeout);
      }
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
      // Don't hide dropdown while loading results
      if (this.loading) {
          return;
      }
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