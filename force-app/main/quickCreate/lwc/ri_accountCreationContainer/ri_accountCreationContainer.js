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

// Shared fields that persist across both form types
// NOTE: Keep contact first/last names out of cross-tab transfer.
// For Commercial tab, contact names should not be auto-derived
// from Personal insured/search name.
const SHARED_FIELDS = [
    'leadSource',
    'customerAccountId',
    'partnerAccountId',
    'streetAddress',
    'city',
    'state',
    'zipCode',
    'country',
    'email',
    'phone',
];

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

    /**
     * Search data from the lookup step to prefill form fields.
     * Expected shape: { searchText, accountName, firstName, lastName }
     * @type {Object}
     */
    @api initialData;

    // =========================================================================
    // TRACKED STATE PROPERTIES
    // =========================================================================

    @track _activeTab = TAB_PERSONAL;
    @track _personalFormState = null;
    @track _commercialFormState = null;

    // =========================================================================
    // COMPUTED PROPERTIES
    // =========================================================================

    get isPersonalTab() {
        return this._activeTab === TAB_PERSONAL;
    }

    get isCommercialTab() {
        return this._activeTab === TAB_COMMERCIAL;
    }

    get personalFormData() {
        // Saved state takes priority over initial data
        if (this._personalFormState) {
            return { ...this._personalFormState };
        }
        if (!this.initialData) {
            return null;
        }
        return {
            insuredName: this.initialData.accountName || '',
            firstName: this.initialData.firstName || '',
            lastName: this.initialData.lastName || '',
        };
    }

    get commercialFormData() {
        // Saved state takes priority over initial data
        if (this._commercialFormState) {
            return { ...this._commercialFormState };
        }
        if (!this.initialData) {
            return null;
        }
        return {
            businessName: this.initialData.accountName || '',
        };
    }

    get personalTabClass() {
        return this._activeTab === TAB_PERSONAL
            ? 'tab-button tab-active'
            : 'tab-button tab-inactive';
    }

    get commercialTabClass() {
        return this._activeTab === TAB_COMMERCIAL
            ? 'tab-button tab-active'
            : 'tab-button tab-inactive';
    }

    // =========================================================================
    // PUBLIC API METHODS
    // =========================================================================

    @api
    getActiveTab() {
        return this._activeTab;
    }

    @api
    switchTab(tabName) {
        if (tabName === TAB_PERSONAL || tabName === TAB_COMMERCIAL) {
            this.saveCurrentFormState();
            this._activeTab = tabName;
            this.dispatchTabChangeEvent(tabName);
        }
    }

    @api
    reset() {
        this._activeTab = TAB_PERSONAL;
        this._personalFormState = null;
        this._commercialFormState = null;
    }

    // =========================================================================
    // EVENT HANDLERS
    // =========================================================================

    handleTabClick(event) {
        const selectedTab = event.currentTarget.dataset.tab;
        if (selectedTab !== this._activeTab) {
            this.saveCurrentFormState();
            this.transferSharedFields(this._activeTab, selectedTab);
            this._activeTab = selectedTab;
            this.dispatchTabChangeEvent(selectedTab);
        }
    }

    handleAccountCreated(event) {
        this.dispatchEvent(
            new CustomEvent('accountcreated', {
                detail: event.detail,
                bubbles: true,
                composed: true,
            })
        );
    }

    handleFormCancelled(event) {
        this.dispatchEvent(
            new CustomEvent('formcancelled', {
                detail: event.detail,
                bubbles: true,
                composed: true,
            })
        );
    }

    // =========================================================================
    // PRIVATE METHODS
    // =========================================================================

    saveCurrentFormState() {
        if (this._activeTab === TAB_PERSONAL) {
            const form = this.template.querySelector(
                'c-ri_personal-account-form'
            );
            if (form) {
                this._personalFormState = form.getFormData();
            }
        } else if (this._activeTab === TAB_COMMERCIAL) {
            const form = this.template.querySelector(
                'c-ri_commercial-account-form'
            );
            if (form) {
                this._commercialFormState = form.getFormData();
            }
        }
    }

    transferSharedFields(fromTab, toTab) {
        const sourceState =
            fromTab === TAB_PERSONAL
                ? this._personalFormState
                : this._commercialFormState;
        if (!sourceState) {
            return;
        }
        const targetState =
            toTab === TAB_PERSONAL
                ? this._personalFormState || {}
                : this._commercialFormState || {};

        // Current form's shared fields always override the target
        SHARED_FIELDS.forEach((field) => {
            if (sourceState[field]) {
                targetState[field] = sourceState[field];
            }
        });

        // Map insuredName (personal) ↔ businessName (commercial), always overriding
        if (
            fromTab === TAB_PERSONAL &&
            toTab === TAB_COMMERCIAL &&
            sourceState.insuredName
        ) {
            targetState.businessName = sourceState.insuredName;
        } else if (
            fromTab === TAB_COMMERCIAL &&
            toTab === TAB_PERSONAL &&
            sourceState.businessName
        ) {
            targetState.insuredName = sourceState.businessName;
        }

        if (toTab === TAB_PERSONAL) {
            this._personalFormState = { ...targetState };
        } else {
            this._commercialFormState = { ...targetState };
        }
    }

    dispatchTabChangeEvent(tabName) {
        this.dispatchEvent(
            new CustomEvent('tabchange', {
                detail: {
                    tab: tabName,
                    isPersonal: tabName === TAB_PERSONAL,
                    isCommercial: tabName === TAB_COMMERCIAL,
                },
            })
        );
    }
}
