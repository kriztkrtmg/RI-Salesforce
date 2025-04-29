import { LightningElement, api } from 'lwc';
import getRemovedDriverIds from '@salesforce/apex/RI_SR_TaskController.getRemovedDriverIds';
import getRemovedDrivers from '@salesforce/apex/RI_SR_DriverController.getRemovedDrivers';

/**
 * Lightning Web Component to display a list of removed drivers associated with a given Task record.
 * The component fetches the driver IDs from a Task record and retrieves full driver records to display in a data table.
 */
export default class RemovedDrivers extends LightningElement {
    // Public property to receive the Task record ID from parent or flexipage
    @api recordId;

    // Stores the list of driver records to be displayed
    drivers;

    // Stores any error message for display or debugging
    error;

    // Column configuration for lightning-datatable
    columns = [
        { label: 'First Name', fieldName: 'VRNA__Driver_GivenName__c' },
        { label: 'Last Name', fieldName: 'VRNA__Driver_Surname__c' },
        { label: 'Date of Birth', fieldName: 'VRNA__Driver_BirthDate__c' },
        { label: 'License #', fieldName: 'VRNA__Driver_LicenseNumberIdentifier__c' },
        { label: 'License Effective Date', fieldName: 'VRNA__Driver_LicensedDate__c', type: 'date' },
        {
            label: 'Asset Link',
            fieldName: 'assetUrl', // Dynamically generated link to driver record
            type: 'url',
            typeAttributes: { label: 'View', target: '_blank' }
        }
    ];

    /**
     * Lifecycle hook called when the component is inserted into the DOM.
     * Triggers data loading logic if a recordId is provided.
     */
    connectedCallback() {
        if (this.recordId) {
            this.loadRemovedDriverData();
        }
    }

    /**
     * Getter to determine whether there are any driver records to display.
     * Used in the template to conditionally render content.
     */
    get hasDrivers() {
        return this.drivers && this.drivers.length > 0;
    }

    /**
     * Loads removed driver IDs and their full records from the backend,
     * then processes them to add a dynamic URL for each record.
     */
    loadRemovedDriverData() {
        getRemovedDriverIds({ taskId: this.recordId })
            .then(ids => {
                if (ids) {
                    // If IDs exist, fetch driver records
                    return getRemovedDrivers({ commaSeparatedIds: ids });
                } else {
                    this.drivers = []; // No IDs found
                }
            })
            .then(data => {
                if (data) {
                    // Add a dynamic asset URL for each driver record
                    this.drivers = data.map(driver => ({
                        ...driver,
                        assetUrl: driver.Id ? `/lightning/r/VRNA__PL_Schedule__c/${driver.Id}/view` : null
                    }));
                }
            })
            .catch(error => {
                // Handle and store any error that occurs during data retrieval
                this.error = error.body?.message || error.message;
                this.drivers = undefined;
            });
    }
}