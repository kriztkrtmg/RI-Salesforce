/**
 * Account Creation Container Component
 * 
 * Parent container that manages tab switching between Personal and Commercial
 * account creation forms. Handles communication between parent and child components.
 * 
 * @module ri_accountCreationContainer
 * @author Renegade Insurance
 */

import { LightningElement, api, track } from 'lwc';

// Constants
const TAB_PERSONAL = 'personal';
const TAB_COMMERCIAL = 'commercial';

export default class Ri_accountCreationContainer extends LightningElement {
    
    // =========================================================================
    // PUBLIC API PROPERTIES
    // =========================================================================
    
    /**
     * Sets the initial active tab
     * @type {string}
     */
    @api
    get initialTab() {
        return this._activeTab;
    }
    set initialTab(value) {
        if (value === TAB_PERSONAL || value === TAB_COMMERCIAL) {
            this._activeTab = value;
        }
    }

    // =========================================================================
    // TRACKED STATE PROPERTIES
    // =========================================================================
    
    @track _activeTab = TAB_PERSONAL;

    // =========================================================================
    // COMPUTED PROPERTIES
    // =========================================================================
    
    /**
     * Returns true if Personal tab is active
     * @returns {boolean}
     */
    get isPersonalTab() {
        return this._activeTab === TAB_PERSONAL;
    }

    /**
     * Returns true if Commercial tab is active
     * @returns {boolean}
     */
    get isCommercialTab() {
        return this._activeTab === TAB_COMMERCIAL;
    }

    /**
     * Returns CSS class for Personal tab
     * @returns {string}
     */
    get personalTabClass() {
        return this._activeTab === TAB_PERSONAL 
            ? 'tab-button tab-active' 
            : 'tab-button tab-inactive';
    }

    /**
     * Returns CSS class for Commercial tab
     * @returns {string}
     */
    get commercialTabClass() {
        return this._activeTab === TAB_COMMERCIAL 
            ? 'tab-button tab-active' 
            : 'tab-button tab-inactive';
    }

    // =========================================================================
    // PUBLIC API METHODS
    // =========================================================================
    
    /**
     * Gets the currently active tab
     * @returns {string} - 'personal' or 'commercial'
     */
    @api
    getActiveTab() {
        return this._activeTab;
    }

    /**
     * Programmatically switches to a specific tab
     * @param {string} tabName - 'personal' or 'commercial'
     */
    @api
    switchTab(tabName) {
        if (tabName === TAB_PERSONAL || tabName === TAB_COMMERCIAL) {
            this._activeTab = tabName;
            this.dispatchTabChangeEvent(tabName);
        }
    }

    /**
     * Resets the container to its initial state
     */
    @api
    reset() {
        this._activeTab = TAB_PERSONAL;
    }

    // =========================================================================
    // EVENT HANDLERS
    // =========================================================================
    
    /**
     * Handles tab click events
     * @param {Event} event - Click event from tab button
     */
    handleTabClick(event) {
        const selectedTab = event.currentTarget.dataset.tab;
        
        if (selectedTab !== this._activeTab) {
            this._activeTab = selectedTab;
            this.dispatchTabChangeEvent(selectedTab);
        }
    }

    /**
     * Handles account created event from child forms
     * @param {CustomEvent} event - Account created event with detail
     */
    handleAccountCreated(event) {
        // Re-dispatch the event to parent components
        this.dispatchEvent(new CustomEvent('accountcreated', {
            detail: event.detail,
            bubbles: true,
            composed: true
        }));
    }

    /**
     * Handles form cancelled event from child forms
     * @param {CustomEvent} event - Form cancelled event
     */
    handleFormCancelled(event) {
        // Re-dispatch the event to parent components
        this.dispatchEvent(new CustomEvent('formcancelled', {
            detail: event.detail,
            bubbles: true,
            composed: true
        }));
    }

    // =========================================================================
    // PRIVATE METHODS
    // =========================================================================
    
    /**
     * Dispatches custom event when tab changes
     * @param {string} tabName - Name of the newly selected tab
     * @private
     */
    dispatchTabChangeEvent(tabName) {
        this.dispatchEvent(new CustomEvent('tabchange', {
            detail: { 
                tab: tabName,
                isPersonal: tabName === TAB_PERSONAL,
                isCommercial: tabName === TAB_COMMERCIAL
            }
        }));
    }
}
