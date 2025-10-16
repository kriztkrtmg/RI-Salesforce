import { LightningElement, api, wire, track } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getVehicleSchedules from '@salesforce/apex/RI_VehicleScheduleService.getVehicleSchedulesForPolicyLWC';
import getDriverSchedules from '@salesforce/apex/RI_DriverScheduleService.getDriverSchedulesForPolicyLWC';
import getPremisesSchedules from '@salesforce/apex/RI_RiskLocationService.getSchedulesForPolicyLWC';
import getVehicleRecordTypeId from '@salesforce/apex/RI_VehicleScheduleService.getVehicleRecordTypeIdForLWC';
import getDriverRecordTypeId from '@salesforce/apex/RI_DriverScheduleService.getDriverRecordTypeIdForLWC';
import getPremisesRecordTypeId from '@salesforce/apex/RI_RiskLocationService.getPremisesRecordTypeIdForLWC';

export default class RiSchedulesDisplay extends LightningElement {
    @api recordId;
    @api objectApiName;
    
    @track policyId;
    @track vehicleSchedules = [];
    @track driverSchedules = [];
    @track premisesSchedules = [];
    @track loading = true;
    @track error;
    @track activeSections = ['vehicles', 'drivers', 'premises'];

    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: ['Underwriting_Submission__c.Policy__c'] 
    })
    wiredUnderwritingSubmission({ error, data }) {
        if (data) {
            this.policyId = data.fields.Policy__c.value;
            this.loadSchedules();
        } else if (error) {
            this.error = error.message || error.body?.message || 'Error retrieving policy information';
            this.loading = false;
        }
    }

    // Vehicle table columns
    vehicleColumns = [
        { label: 'Year', fieldName: 'year', type: 'text' },
        { label: 'Make', fieldName: 'make', type: 'text' },
        { label: 'Model', fieldName: 'model', type: 'text' },
        { label: 'VIN', fieldName: 'vin', type: 'text' },
        { label: 'Cost New', fieldName: 'costNew', type: 'currency', typeAttributes: { currencyCode: 'USD' } },
        { label: 'Mileage', fieldName: 'mileage', type: 'number' }
    ];

    // Driver table columns
    driverColumns = [
        { label: 'Driver Full Name', fieldName: 'displayName', type: 'text' },
        { label: 'Gender', fieldName: 'gender', type: 'text' },
        { label: 'Date of Birth', fieldName: 'dateOfBirth', type: 'date' },
        { label: 'Marital Status', fieldName: 'maritalStatus', type: 'text' },
        { label: 'Driver\'s License Number', fieldName: 'driversLicenseNumber', type: 'text' },
        { label: 'State Licensed', fieldName: 'stateLicensed', type: 'text' }
    ];

    // Premises table columns
    premisesColumns = [
        { label: 'Full Address', fieldName: 'fullAddress', type: 'text' },
        { label: 'Street', fieldName: 'street', type: 'text' },
        { label: 'City', fieldName: 'city', type: 'text' },
        { label: 'State', fieldName: 'state', type: 'text' },
        { label: 'Country', fieldName: 'country', type: 'text' },
        { label: 'Postal Code', fieldName: 'postalCode', type: 'text' }
    ];

    get hasVehicleSchedules() {
        return this.vehicleSchedules && this.vehicleSchedules.length > 0;
    }

    get hasDriverSchedules() {
        return this.driverSchedules && this.driverSchedules.length > 0;
    }

    get hasPremisesSchedules() {
        return this.premisesSchedules && this.premisesSchedules.length > 0;
    }

    get vehicleCount() {
        return this.vehicleSchedules ? this.vehicleSchedules.length : 0;
    }

    get driverCount() {
        return this.driverSchedules ? this.driverSchedules.length : 0;
    }

    get premisesCount() {
        return this.premisesSchedules ? this.premisesSchedules.length : 0;
    }

    async loadSchedules() {
        if (!this.policyId) {
            return;
        }

        try {
            this.loading = true;
            
            // Get record type IDs first
            const [vehicleRecordTypeId, driverRecordTypeId, premisesRecordTypeId] = await Promise.all([
                getVehicleRecordTypeId(),
                getDriverRecordTypeId(),
                getPremisesRecordTypeId()
            ]);
            
            // Load all schedules in parallel
            const [vehicleResult, driverResult, premisesResult] = await Promise.all([
                getVehicleSchedules({ policyId: this.policyId, vehicleRecordTypeId: vehicleRecordTypeId }),
                getDriverSchedules({ policyId: this.policyId, driverRecordTypeId: driverRecordTypeId }),
                getPremisesSchedules({ policyId: this.policyId, premisesRecordTypeId: premisesRecordTypeId })
            ]);

            this.vehicleSchedules = vehicleResult || [];
            this.driverSchedules = driverResult || [];
            this.premisesSchedules = premisesResult || [];

        } catch (error) {
            this.error = error.message || error.body?.message || 'An error occurred while loading schedules';
        } finally {
            this.loading = false;
        }
    }
}
