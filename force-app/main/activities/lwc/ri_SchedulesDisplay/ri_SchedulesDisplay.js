import { LightningElement, api, track, wire } from 'lwc';
import { getRecord } from 'lightning/uiRecordApi';
import getDriverSchedules from '@salesforce/apex/RI_DriverScheduleService.getDriverSchedulesForPolicyLWC';
import getDriverRecordTypeId from '@salesforce/apex/RI_DriverScheduleService.getDriverRecordTypeIdForLWC';
import getPremisesSchedules from '@salesforce/apex/RI_RiskLocationService.getSchedulesForPolicyLWC';
import getPremisesRecordTypeId from '@salesforce/apex/RI_RiskLocationService.getPremisesRecordTypeIdForLWC';
import getVehicleSchedules from '@salesforce/apex/RI_VehicleScheduleService.getVehicleSchedulesForPolicyLWC';
import getVehicleRecordTypeId from '@salesforce/apex/RI_VehicleScheduleService.getVehicleRecordTypeIdForLWC';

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
        fields: ['Underwriting_Submission__c.Policy__c'],
        recordId: '$recordId'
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
        { fieldName: 'year', label: 'Year', type: 'text' },
        { fieldName: 'make', label: 'Make', type: 'text' },
        { fieldName: 'model', label: 'Model', type: 'text' },
        { fieldName: 'vin', label: 'VIN', type: 'text' },
        { fieldName: 'costNew', label: 'Cost New', type: 'currency', typeAttributes: { currencyCode: 'USD' } },
        { fieldName: 'mileage', label: 'Mileage', type: 'text' }
    ];

    // Driver table columns
    driverColumns = [
        { fieldName: 'displayName', label: 'Driver Full Name', type: 'text' },
        { fieldName: 'gender', label: 'Gender', type: 'text' },
        { fieldName: 'dateOfBirth', label: 'Date of Birth', type: 'date' },
        { fieldName: 'maritalStatus', label: 'Marital Status', type: 'text' },
        { fieldName: 'driversLicenseNumber', label: 'Driver\'s License Number', type: 'text' },
        { fieldName: 'stateLicensed', label: 'State Licensed', type: 'text' }
    ];

    // Premises table columns
    premisesColumns = [
        { fieldName: 'fullAddress', label: 'Full Address', type: 'text' },
        { fieldName: 'street', label: 'Street', type: 'text' },
        { fieldName: 'city', label: 'City', type: 'text' },
        { fieldName: 'state', label: 'State', type: 'text' },
        { fieldName: 'country', label: 'Country', type: 'text' },
        { fieldName: 'postalCode', label: 'Postal Code', type: 'text' }
    ];

    get hasVehicleSchedules() {
        return Boolean(this.vehicleSchedules && this.vehicleSchedules.length > 0);
    }

    get hasDriverSchedules() {
        return Boolean(this.driverSchedules && this.driverSchedules.length > 0);
    }

    get hasPremisesSchedules() {
        return Boolean(this.premisesSchedules && this.premisesSchedules.length > 0);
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
                getVehicleSchedules({ policyId: this.policyId, vehicleRecordTypeId }),
                getDriverSchedules({ driverRecordTypeId, policyId: this.policyId }),
                getPremisesSchedules({ policyId: this.policyId, premisesRecordTypeId })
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
