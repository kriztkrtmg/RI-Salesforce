import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createPolicy from '@salesforce/apex/RI_TruckingIntakeController.createPolicy';

export default class RiTruckingIntakeForm extends LightningElement {
    @api recordId; // Account Id
    
    // Business & Contact Information
    submissionDate = new Date().toISOString().split('T')[0];
    businessName = '';
    dba = '';
    phoneNumber = '';
    terminalAddress = '';
    mailingAddress = '';
    yearsInBusiness = '';

    // Owner & Identification Details
    dotNumber = '';
    mcNumber = '';
    ownerName = '';
    ownerDob = '';
    feinTaxId = '';
    ownerPhoneNumber = '';
    ownerAddress = '';
    ownerYearsExperience = '';
    ownerLicenseNumber = '';
    ownerLicenseState = '';

    // Vehicle Information
    selectedVehicleType = '';
    showVehicleForm = false;
    vehicleYear = '';
    vehicleMake = '';
    vehicleModel = '';
    vehicleVin = '';
    vehicleValue = '';
    vehicles = [];

    // Driver Information
    driverName = '';
    driverDob = '';
    driverDoh = '';
    driverLicenseNumber = '';
    driverLicenseState = '';
    driverYearsExperience = '';
    drivers = [];

    // Coverage & Insurance Details
    radiusOfOperation = '';
    unlimitedCoverage = false;
    motorTruckCargoLimit = '';
    commoditiesHauled = '';
    trailerInterchangeLimit = '';
    nonOwnedTrailerLimit = '';
    generalLiabilityCoverage = '';

    // State options for dropdowns
    stateOptions = [
        { label: 'Alabama', value: 'AL' },
        { label: 'Alaska', value: 'AK' },
        // Add all other states...
    ];

    // Vehicle type options
    vehicleTypeOptions = [
        { label: 'Tractors or Box Trucks', value: 'Tractors' },
        { label: 'Trailer', value: 'Trailer' }
    ];

    handleVehicleTypeChange(event) {
        this.selectedVehicleType = event.detail.value;
        this.showVehicleForm = true;
    }

    addVehicleForm() {
        const vehicle = {
            type: this.selectedVehicleType,
            year: this.vehicleYear,
            make: this.vehicleMake,
            model: this.vehicleModel,
            vin: this.vehicleVin,
            value: this.vehicleValue
        };
        this.vehicles.push(vehicle);
        
        // Reset form
        this.vehicleYear = '';
        this.vehicleMake = '';
        this.vehicleModel = '';
        this.vehicleVin = '';
        this.vehicleValue = '';
    }

    addDriverForm() {
        const driver = {
            name: this.driverName,
            dob: this.driverDob,
            doh: this.driverDoh,
            licenseNumber: this.driverLicenseNumber,
            licenseState: this.driverLicenseState,
            yearsExperience: this.driverYearsExperience
        };
        this.drivers.push(driver);
        
        // Reset form
        this.driverName = '';
        this.driverDob = '';
        this.driverDoh = '';
        this.driverLicenseNumber = '';
        this.driverLicenseState = '';
        this.driverYearsExperience = '';
    }

    handleSubmit() {
        // Validate required fields
        if (!this.validateForm()) {
            return;
        }

        const policyData = {
            accountId: this.recordId,
            businessInfo: {
                businessName: this.businessName,
                dba: this.dba,
                phoneNumber: this.phoneNumber,
                terminalAddress: this.terminalAddress,
                mailingAddress: this.mailingAddress,
                yearsInBusiness: this.yearsInBusiness
            },
            ownerInfo: {
                dotNumber: this.dotNumber,
                mcNumber: this.mcNumber,
                ownerName: this.ownerName,
                ownerDob: this.ownerDob,
                feinTaxId: this.feinTaxId,
                ownerPhoneNumber: this.ownerPhoneNumber,
                ownerAddress: this.ownerAddress,
                ownerYearsExperience: this.ownerYearsExperience,
                ownerLicenseNumber: this.ownerLicenseNumber,
                ownerLicenseState: this.ownerLicenseState
            },
            vehicles: this.vehicles,
            drivers: this.drivers,
            coverageInfo: {
                radiusOfOperation: this.radiusOfOperation,
                unlimitedCoverage: this.unlimitedCoverage,
                motorTruckCargoLimit: this.motorTruckCargoLimit,
                commoditiesHauled: this.commoditiesHauled,
                trailerInterchangeLimit: this.trailerInterchangeLimit,
                nonOwnedTrailerLimit: this.nonOwnedTrailerLimit,
                generalLiabilityCoverage: this.generalLiabilityCoverage
            }
        };

        createPolicy({ policyData: policyData })
            .then(() => {
                this.showToast('Success', 'Policy created successfully', 'success');
                // Reset form or navigate away
            })
            .catch(error => {
                this.showToast('Error', error.body.message, 'error');
            });
    }

    handleCancel() {
        // Reset form or navigate away
    }

    validateForm() {
        // Add validation logic here
        return true;
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    }
}