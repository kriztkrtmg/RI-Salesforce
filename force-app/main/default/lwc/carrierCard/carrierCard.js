import { LightningElement, api, track } from 'lwc';

export default class CarrierCard extends LightningElement {
    @api carrier;
    @track showAllStates = false;

    get loginBadgeClass() {
        return this.carrier.loginStatus === 'Login Set'
            ? 'login-badge login-badge-success'
            : 'login-badge login-badge-warning';
    }

    get statesArray() {
        // Convert availability object to array: [{name: 'TX', policies: 'Auto, Home'}, ...]
        const result = [];
        if (!this.carrier?.availability) return result;
        for (const [policy, states] of Object.entries(this.carrier.availability)) {
            states.forEach(state => {
                let found = result.find(r => r.name === state);
                if (found) {
                    found.policies += ', ' + policy;
                } else {
                    result.push({ name: state, policies: policy });
                }
            });
        }
        return result;
    }

    get displayStates() {
        return this.showAllStates ? this.statesArray : this.statesArray.slice(0, 2);
    }

    get hasMoreStates() {
        return this.statesArray.length > 2 && !this.showAllStates;
    }

    get remainingStatesCount() {
        return this.statesArray.length - 2;
    }

    handleShowAllStates() {
        this.showAllStates = true;
    }

    handleViewDetails() {
        // Dispatch event to parent component
        this.dispatchEvent(new CustomEvent('viewdetails', {
            detail: this.carrier
        }));
    }

    handleSetLogin() {
        // Dispatch event to parent component
        this.dispatchEvent(new CustomEvent('setlogin', {
            detail: this.carrier
        }));
    }
} 