import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_PremisesDetails extends LightningElement {
    @api recordId;
    @api completedPremisesIds = new Set();
    @track premises = [];
    @track existingPremises = [];
    @track isLoading = false;

    premisesCounter = 0;

    connectedCallback() {
        this.loadExistingPremises();
    }

    async loadExistingPremises() {
        // This would typically load existing premises from the policy
        // For now, we'll start with an empty array
        this.existingPremises = [];
    }

    addPremises() {
        this.premisesCounter++;
        const newPremises = {
            id: this.premisesCounter,
            displayNumber: this.premises.length + 1,
            street: '',
            city: '',
            state: '',
            country: 'United States',
            postalCode: '',
            errors: {}
        };
        this.premises = [...this.premises, newPremises];
        this.dispatchPremisesDataChange();
    }

    removePremises(event) {
        const premisesId = parseInt(event.target.dataset.id);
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
        const premisesId = parseInt(event.target.dataset.id);
        const addressData = event.detail;
        
        this.premises = this.premises.map((premises, i) => {
            if (premises.id === premisesId) {
                const updatedPremises = {
                    ...premises,
                    street: addressData.street || '',
                    city: addressData.city || '',
                    state: addressData.province || addressData.state || '',
                    country: addressData.country === 'US' ? 'United States' : (addressData.country || 'United States'),
                    postalCode: addressData.postalCode || ''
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
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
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
            detail: this.premises,
            bubbles: true
        });
        this.dispatchEvent(event);
    }

    // Save individual premises
    savePremises(event) {
        const premisesId = parseInt(event.target.dataset.id);
        const premises = this.premises.find(p => p.id === premisesId);
        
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
}
