/**
 * @description Component to display risk locations in a tabular format
 * @author Sumee
 */
import { LightningElement, api, wire } from 'lwc';
import getRiskLocations from '@salesforce/apex/RI_SubmitToUnderwriterController.getRiskLocations';

export default class ri_RiskLocationsDisplay extends LightningElement {
    @api recordId;
    
    // Wire the Apex method to get risk locations
    @wire(getRiskLocations, { submissionId: '$recordId' })
    wiredRiskLocations;

    // Get risk locations from the wired data
    get riskLocations() {
        if (this.wiredRiskLocations.data) {
            console.log('Risk Locations Data:', this.wiredRiskLocations.data);
            console.log('Number of Risk Locations:', this.wiredRiskLocations.data.length);
            return this.wiredRiskLocations.data;
        }
        return [];
    }

    // Check if there are any risk locations
    get hasRiskLocations() {
        return this.riskLocations && this.riskLocations.length > 0;
    }

    // Get the error if any
    get error() {
        return this.wiredRiskLocations.error;
    }

    // Get loading state
    get isLoading() {
        return this.wiredRiskLocations.loading;
    }
}
