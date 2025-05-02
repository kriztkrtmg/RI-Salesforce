/**
 * @description       : Search bar component for policy pipeline 
 * @author            : Sankalpa KC
 * @group             : Policy Pipeline
 * @last modified on  : 05-02-2025
 * @last modified by  : Sankalpa KC
 **/
import { LightningElement, api } from 'lwc';

const DEBOUNCE_DELAY = 300; // Debounce delay in ms

export default class PolicyPipelineSearchBar extends LightningElement {
    @api 
    searchTerm = '';
    
    debounceTimeout;
    
    /**
     * @description Handles key up event in search input with debounce
     * @param {Event} event - KeyUp event from input
     */
    handleSearchKeyUp(event) {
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
    
    /**
     * @description Handles clearing the search
     */
    handleClearSearch() {
        this.searchTerm = '';
        this.dispatchSearchEvent();
    }
    
    /**
     * @description Dispatches search event with current search term
     */
    dispatchSearchEvent() {
        const searchEvent = new CustomEvent('search', {
            detail: {
                searchTerm: this.searchTerm
            }
        });
        this.dispatchEvent(searchEvent);
    }
} 