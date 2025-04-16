import { LightningElement, api, wire } from 'lwc';
import getRelatedDriversAndVehicles from '@salesforce/apex/RI_RelatedServiceRecordsController.getRelatedDriversAndVehicles';

export default class RelatedDriversVehicles extends LightningElement {
    @api recordId;

    drivers = [];
    vehicles = [];

    get hasRecords() {
        return (this.drivers && this.drivers.length > 0) || (this.vehicles && this.vehicles.length > 0);
    }

    driverColumns = [
        { label: 'First Name', fieldName: 'First_Name__c' },
        { label: 'Last Name', fieldName: 'Last_Name__c' },
        { label: 'Date of Birth', fieldName: 'Date_of_Birth__c', type: 'date' },
        { label: 'License #', fieldName: 'License_Number__c' },
        { label: 'License Effective Date', fieldName: 'Licensed_Date__c', type: 'date' },
        {
            label: 'Asset Link',
            fieldName: 'recordLink',
            type: 'url',
            typeAttributes: { label: 'View', target: '_blank' }
        }
    ];

    vehicleColumns = [
        { label: 'VIN', fieldName: 'VIN__c' },
        { label: 'Year', fieldName: 'Year__c' },
        { label: 'Make', fieldName: 'Make__c' },
        { label: 'Model', fieldName: 'Model__c' },
        {
            label: 'Asset Link',
            fieldName: 'recordLink',
            type: 'url',
            typeAttributes: { label: 'View', target: '_blank' }
        }
    ];

    @wire(getRelatedDriversAndVehicles, { taskRef: '$recordId' })
    wiredData({ data, error }) {
        if (data) {
            this.drivers = data.drivers.map(driver => ({
                ...driver,
                recordLink: `/lightning/r/SR_Driver__c/${driver.Id}/view`
            }));
            this.vehicles = data.vehicles.map(vehicles => ({
                ...vehicles,
                recordLink: `/lightning/r/SR_Vehicle__c/${vehicles.Id}/view`
            }));
        } else if (error) {
            console.error('Error fetching related records:', error);
        }
    }
}