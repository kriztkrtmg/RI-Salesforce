import { LightningElement, api } from 'lwc';

const DEBOUNCE_DELAY = 300; // Debounce delay in ms

export default class Ri_SearchBar extends LightningElement {
    @api searchPlaceholder = 'Search';
    @api searchTerm = '';

    debounceTimeout;

    handleSearch(event) {
        const value = event.target.value;
        
        // Clear any existing timeout
        clearTimeout(this.debounceTimeout);
        
        // Set a new timeout
        this.debounceTimeout = setTimeout(() => {
            // Only dispatch event if value has changed
            if (this.searchTerm !== value) {
                this.searchTerm = value;
                this.dispatchSearchEvent();
            }
        }, DEBOUNCE_DELAY);
    }

    handleClearSearch() {
        this.searchTerm = '';
        this.dispatchSearchEvent();
    }

    dispatchSearchEvent() {
        const searchEvent = new CustomEvent('search', {
            detail: {
                searchTerm: this.searchTerm
            }
        });
        this.dispatchEvent(searchEvent);
    }

}