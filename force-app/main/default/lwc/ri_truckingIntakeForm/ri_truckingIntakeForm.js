import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createPolicy from '@salesforce/apex/RI_TruckingIntakeService.createPolicy';

export default class RiTruckingIntakeForm extends LightningElement {
    @api recordId; // Account Id
    
    // Business & Contact Information
    @track submissionDate = new Date().toISOString().split('T')[0];
    @track businessName = '';
    @track dba = '';
    @track phoneNumber = '';
    @track terminalAddress = '';
    @track mailingAddress = '';
    @track yearsInBusiness = '';

    // Owner & Identification Details
    @track dotNumber = '';
    @track mcNumber = '';
    @track ownerName = '';
    @track ownerDob = '';
    @track feinTaxId = '';
    @track ownerPhoneNumber = '';
    @track ownerAddress = '';
    @track ownerYearsExperience = '';
    @track ownerLicenseNumber = '';
    @track ownerLicenseState = '';

    // Vehicle Information
    @track selectedVehicleType = '';
    @track showVehicleForm = false;
    @track vehicleYear = '';
    @track vehicleMake = '';
    @track vehicleModel = '';
    @track vehicleVin = '';
    @track vehicleValue = '';
    @track vehicles = [];

    // Driver Information
    @track driverName = '';
    @track driverDob = '';
    @track driverDoh = '';
    @track driverLicenseNumber = '';
    @track driverLicenseState = '';
    @track driverYearsExperience = '';
    @track drivers = [];

    // Coverage & Insurance Details
    @track radiusOfOperation = '';
    @track unlimitedCoverage = false;
    @track motorTruckCargoLimit = '';
    @track commoditiesHauled = '';
    @track trailerInterchangeLimit = '';
    @track nonOwnedTrailerLimit = '';
    @track generalLiabilityCoverage = '';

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