import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const DEFAULT_COUNTRY = 'United States';
const US_COUNTRY_CODE = 'US';
const INCREMENT_BY_ONE = 1;
const ZERO = 0;

export default class Ri_PremisesDetails extends LightningElement {
    @api recordId;
    @api completedPremisesIds = new Set();
    @track premises = [];
    @track existingPremises = [];
    @track isLoading = false;

    premisesCounter = ZERO;

    connectedCallback() {
        this.loadExistingPremises();
    }

    async loadExistingPremises() {
        // This would typically load existing premises from the policy
        // For now, we'll start with an empty array
        this.existingPremises = [];
    }

    addPremises() {
        this.premisesCounter += INCREMENT_BY_ONE;
        const newPremises = {
            city: '',
            country: DEFAULT_COUNTRY,
            displayNumber: this.premises.length + INCREMENT_BY_ONE,
            errors: {},
            id: this.premisesCounter,
            postalCode: '',
            state: '',
            street: ''
        };
        this.premises = [...this.premises, newPremises];
        this.dispatchPremisesDataChange();
    }

    removePremises(event) {
        const premisesId = parseInt(event.target.dataset.id, 10);
        this.premises = this.premises.filter(premises => premises.id !== premisesId);
        // Renumber premises after removal
        this.renumberPremises();
    }

    renumberPremises() {
        this.premises = this.premises.map((premises, index) => {
            const updatedPremises = { ...premises };
            updatedPremises.displayNumber = index + 1;
            return updatedPremises;
        });
        // Force reactivity by creating a new array
        this.premises = [...this.premises];
        this.dispatchPremisesDataChange();
    }

    handlePremisesChange(event) {
        const premisesId = parseInt(event.target.dataset.id, 10);
        const addressData = event.detail;
        
        this.premises = this.premises.map((premises, index) => {
            if (premises.id === premisesId) {
                let countryValue = DEFAULT_COUNTRY;
                if (addressData.country === US_COUNTRY_CODE) {
                    countryValue = DEFAULT_COUNTRY;
                } else if (addressData.country) {
                    countryValue = addressData.country;
                }
                
                const updatedPremises = {
                    ...premises,
                    city: addressData.city || '',
                    country: countryValue,
                    postalCode: addressData.postalCode || '',
                    state: addressData.province || addressData.state || '',
                    street: addressData.street || ''
                };
                return updatedPremises;
            }
            return premises;
        });
        
        // Force reactivity by creating a new array
        this.premises = [...this.premises];
        this.dispatchPremisesDataChange();
    }

    validatePremises() {
        let isValid = true;
        const updatedPremises = this.premises.map(premises => {
            const errors = {};
            
            // Only validate incomplete premises
            if (!this.isPremisesCompleted(premises.id)) {
                if (!premises.street) {
                    errors.street = 'Street address is required';
                    isValid = false;
                }
                if (!premises.city) {
                    errors.city = 'City is required';
                    isValid = false;
                }
                if (!premises.state) {
                    errors.state = 'State is required';
                    isValid = false;
                }
                if (!premises.postalCode) {
                    errors.postalCode = 'Postal code is required';
                    isValid = false;
                }
            }
            
            return { ...premises, errors };
        });
        
        this.premises = updatedPremises;
        return isValid;
    }

    get hasPremises() {
        return this.premises.length > 0;
    }

    get hasExistingPremises() {
        return this.existingPremises.length > 0;
    }

    // Helper method to check if a premises is completed
    isPremisesCompleted(premisesId) {
        return this.completedPremisesIds && this.completedPremisesIds.has(premisesId);
    }

    // Getter to return only incomplete premises for display
    get incompletePremises() {
        return this.premises.filter(premises => !this.isPremisesCompleted(premises.id));
    }

    // Getter to return premises that should be displayed in forms
    get premisesToDisplay() {
        return this.premises.filter(premises => !this.isPremisesCompleted(premises.id));
    }

    get premisesCount() {
        return this.premises.length;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ message, title, variant }));
    }

    // Public method to get premises data for parent component
    @api getPremisesData() {
        if (!this.validatePremises()) {
            this.showToast('Validation Error', 'Please fix all validation errors before proceeding', 'error');
            return null;
        }
        return this.premises;
    }

    // Public method to validate premises
    @api validatePremisesData() {
        return this.validatePremises();
    }

    // Public method to delete a premises by ID
    @api deletePremisesById(premisesId) {
        this.premises = this.premises.filter(premises => premises.id !== premisesId);
        this.completedPremisesIds.delete(premisesId);
        this.renumberPremises();
        this.dispatchPremisesDataChange();
    }

    dispatchPremisesDataChange() {
        const event = new CustomEvent('premisesdatachange', {
            bubbles: true,
            detail: this.premises
        });
        this.dispatchEvent(event);
    }

    // Save individual premises
    savePremises(event) {
        const premisesId = parseInt(event.target.dataset.id, 10);
        const premises = this.premises.find(prem => prem.id === premisesId);
        
        if (!premises) {
            this.showErrorToast('Premises not found');
            return;
        }

        // Validate the specific premises
        const errors = {};
        let isValid = true;

        if (!premises.street) {
            errors.street = 'Street address is required';
            isValid = false;
        }
        if (!premises.city) {
            errors.city = 'City is required';
            isValid = false;
        }
        if (!premises.state) {
            errors.state = 'State is required';
            isValid = false;
        }
        if (!premises.postalCode) {
            errors.postalCode = 'Postal code is required';
            isValid = false;
        }

        // Update premises with errors
        this.premises = this.premises.map(p => {
            if (p.id === premisesId) {
                return { ...p, errors };
            }
            return p;
        });
        this.premises = [...this.premises];

        if (!isValid) {
            return;
        }

        // Mark premises as completed and dispatch event
        this.completedPremisesIds.add(premisesId);
        this.dispatchPremisesDataChange();
        this.showToast('Success', 'Premises saved successfully', 'success');
    }

    /**
     * @description Edit premises by ID - loads the premises data into the form for editing
     * @param {number} premisesId The ID of the premises to edit
     */
    @api
    editPremises(premisesId) {
        const premises = this.premises.find(p => p.id === premisesId);
        if (premises) {
            // Remove from completed set so it shows in the form
            this.completedPremisesIds.delete(premisesId);
            
            // Clear any existing errors
            premises.errors = {};
            
            // Force reactivity
            this.premises = [...this.premises];
            this.dispatchPremisesDataChange();
            
            this.showToast('Info', 'Premises loaded for editing', 'info');
        }
    }

}
