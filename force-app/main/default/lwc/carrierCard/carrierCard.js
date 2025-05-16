import { LightningElement, api } from 'lwc';

export default class CarrierCard extends LightningElement {
    @api carrier;

    get availabilityList() {
        if (!this.carrier || !this.carrier.availability) return [];
        const lobMap = {
            HOME: 'Homeowners',
            AUTO: 'Personal Auto',
            FLOOD: 'Flood'
        };
        // Sort LOBs alphabetically, and states alphabetically
        return Object.entries(this.carrier.availability)
            .sort(([a], [b]) => (lobMap[a] || a).localeCompare(lobMap[b] || b))
            .map(([lob, states]) => ({
                lineOfBusiness: lobMap[lob] || lob,
                states: [...states].sort().join(', ')
            }));
    }

    handleViewDetails() {
        this.dispatchEvent(new CustomEvent('viewdetails', {
            detail: this.carrier
        }));
    }
} 