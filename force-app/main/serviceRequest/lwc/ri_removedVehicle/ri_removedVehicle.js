import { LightningElement, api } from 'lwc';
import getRemovedVehicleIds from '@salesforce/apex/RI_SR_TaskController.getRemovedVehicleIds';
import getRemovedVehicles from '@salesforce/apex/RI_SR_VehicleController.getRemovedVehicles';

/**
 * Lightning Web Component to display a list of removed vehicles associated with a given Task record.
 * The component fetches the removed vehicle IDs stored in a Task record and retrieves detailed
 * vehicle records from Salesforce to display them in a data table.
 */
export default class RemovedVehicles extends LightningElement {
    // Public property to receive the Task record ID
    @api recordId;

    // Stores the list of vehicle records to be displayed
    vehicles;

    // Stores any error message in case of failure
    error;

    // Column definitions for the lightning-datatable
    columns = [
        { label: 'VIN', fieldName: 'VRNA__Vehicle_VINIdentifier__c' },
        { label: 'Make', fieldName: 'VRNA__Vehicle_ManufacturersName__c' },
        { label: 'Model', fieldName: 'VRNA__Vehicle_ModelName__c' },
        { label: 'Year', fieldName: 'VRNA__Vehicle_ModelYear__c' },
        {
            label: 'Asset Link',
            fieldName: 'assetUrl', // Dynamically generated link to the vehicle record
            type: 'url',
            typeAttributes: { label: 'View', target: '_blank' }
        }
    ];

    /**
     * Lifecycle hook called when the component is added to the DOM.
     * Automatically loads vehicle data if a recordId is available.
     */
    connectedCallback() {
        if (this.recordId) {
            this.loadRemovedVehicleData();
        }
    }

    /**
     * Getter to determine whether there are any vehicles available for display.
     */
    get hasVehicles() {
        return this.vehicles && this.vehicles.length > 0;
    }

    /**
     * Loads the IDs of removed vehicles and fetches corresponding vehicle records.
     * Appends a dynamic Lightning record view URL for each vehicle for easy access.
     */
    loadRemovedVehicleData() {
        getRemovedVehicleIds({ taskId: this.recordId })
            .then(ids => {
                if (ids) {
                    // Fetch vehicle records based on returned IDs
                    return getRemovedVehicles({ commaSeparatedIds: ids });
                } else {
                    // No IDs found
                    this.vehicles = [];
                }
            })
            .then(data => {
                if (data) {
                    // Add a dynamic asset URL for each vehicle record
                    this.vehicles = data.map(vehicle => ({
                        ...vehicle,
                        assetUrl: vehicle.Id ? `/lightning/r/VRNA__PL_Vehicle__c/${vehicle.Id}/view` : null
                    }));
                }
            })
            .catch(error => {
                // Handle and store any error that occurs during the fetch
                this.error = error.body?.message || error.message;
                this.vehicles = undefined;
            });
    }
}