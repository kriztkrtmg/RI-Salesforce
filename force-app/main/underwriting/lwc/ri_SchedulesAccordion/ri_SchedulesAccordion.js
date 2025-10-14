import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_SchedulesAccordion extends LightningElement {
    @api recordId;
    @track activeSections = ['vehicles', 'drivers', 'premises'];
    @track vehicleData = [];
    @track driverData = [];
    @track premisesData = [];
    @track completedVehicleIds = new Set();
    @track completedDriverIds = new Set();
    @track completedPremisesIds = new Set();

    // Vehicle table columns
    vehicleColumns = [
        { label: 'Year', fieldName: 'year', type: 'text' },
        { label: 'Make', fieldName: 'make', type: 'text' },
        { label: 'Model', fieldName: 'model', type: 'text' },
        { label: 'Body', fieldName: 'body', type: 'text' },
        { label: 'VIN', fieldName: 'vin', type: 'text' },
        { label: 'Cost New', fieldName: 'costNew', type: 'currency', typeAttributes: { currencyCode: 'USD' } },
        { label: 'Mileage', fieldName: 'mileage', type: 'number' }
    ];

    // Driver table columns
    driverColumns = [
        { label: 'First Name', fieldName: 'firstName', type: 'text' },
        { label: 'Last Name', fieldName: 'lastName', type: 'text' },
        { label: 'Gender', fieldName: 'gender', type: 'text' },
        { label: 'Date of Birth', fieldName: 'dateOfBirth', type: 'date' },
        { label: 'Marital Status', fieldName: 'maritalStatus', type: 'text' },
        { label: 'License Number', fieldName: 'driversLicenseNumber', type: 'text' },
        { label: 'License State', fieldName: 'stateLicensed', type: 'text' }
    ];

    // Premises table columns
    premisesColumns = [
        { label: 'Street', fieldName: 'street', type: 'text' },
        { label: 'City', fieldName: 'city', type: 'text' },
        { label: 'State', fieldName: 'state', type: 'text' },
        { label: 'Country', fieldName: 'country', type: 'text' },
        { label: 'Postal Code', fieldName: 'postalCode', type: 'text' }
    ];

    get hasVehicleData() {
        return this.vehicleData && this.vehicleData.length > 0;
    }

    get hasDriverData() {
        return this.driverData && this.driverData.length > 0;
    }

    get hasPremisesData() {
        return this.premisesData && this.premisesData.length > 0;
    }

    get vehicleCount() {
        return this.vehicleData ? this.vehicleData.length : 0;
    }

    get driverCount() {
        return this.driverData ? this.driverData.length : 0;
    }

    get premisesCount() {
        return this.premisesData ? this.premisesData.length : 0;
    }

    // Helper methods to check if specific items are completed
    isVehicleCompleted(vehicleId) {
        return this.completedVehicleIds.has(vehicleId);
    }

    isDriverCompleted(driverId) {
        return this.completedDriverIds.has(driverId);
    }

    isPremisesCompleted(premisesId) {
        return this.completedPremisesIds.has(premisesId);
    }

    handleVehicleDataChange(event) {
        const rawData = event.detail || [];
        
        // Track completed vehicles (those with ALL mandatory fields based on entry method)
        this.completedVehicleIds.clear();
        rawData.forEach(vehicle => {
            let isComplete = false;
            
            if (vehicle.vehicleEntryMethod === 'yearMakeModel') {
                isComplete = vehicle.year && vehicle.make && vehicle.model && vehicle.body && vehicle.costNew && vehicle.mileage;
            } else if (vehicle.vehicleEntryMethod === 'vin') {
                isComplete = vehicle.vin && vehicle.vin.length === 17 && vehicle.costNew && vehicle.mileage;
            }
            
            if (isComplete) {
                this.completedVehicleIds.add(vehicle.id);
            }
        });
        
        // Format vehicle data for the table - only show vehicles with ALL mandatory fields based on entry method
        this.vehicleData = rawData
            .filter(vehicle => {
                if (vehicle.vehicleEntryMethod === 'yearMakeModel') {
                    return vehicle.year && vehicle.make && vehicle.model && vehicle.body && vehicle.costNew && vehicle.mileage;
                } else if (vehicle.vehicleEntryMethod === 'vin') {
                    return vehicle.vin && vehicle.vin.length === 17 && vehicle.costNew && vehicle.mileage;
                }
                return false;
            })
            .map((vehicle, index) => ({
                id: index + 1, // Sequential ID for table display
                year: vehicle.year || '',
                make: vehicle.make || '',
                model: vehicle.model || '',
                body: vehicle.body || '',
                vin: vehicle.vin || '',
                costNew: vehicle.costNew || 0,
                mileage: vehicle.mileage || 0
            }));
    }

    handleDriverDataChange(event) {
        const rawData = event.detail || [];
        
        // Track completed drivers (those with ALL mandatory fields)
        this.completedDriverIds.clear();
        rawData.forEach(driver => {
            if (driver.firstName && driver.lastName && driver.gender && driver.dateOfBirth && driver.maritalStatus && driver.driversLicenseNumber && driver.stateLicensed) {
                this.completedDriverIds.add(driver.id);
            }
        });
        
        // Format driver data for the table - only show drivers with ALL mandatory fields
        this.driverData = rawData
            .filter(driver => driver.firstName && driver.lastName && driver.gender && driver.dateOfBirth && driver.maritalStatus && driver.driversLicenseNumber && driver.stateLicensed)
            .map((driver, index) => ({
                id: index + 1, // Sequential ID for table display
                firstName: driver.firstName || '',
                lastName: driver.lastName || '',
                gender: driver.gender || '',
                dateOfBirth: driver.dateOfBirth || '',
                maritalStatus: driver.maritalStatus || '',
                driversLicenseNumber: driver.driversLicenseNumber || '',
                stateLicensed: driver.stateLicensed || ''
            }));
    }

    handlePremisesDataChange(event) {
        const rawData = event.detail || [];
        
        // Track completed premises (those with address filled)
        this.completedPremisesIds.clear();
        rawData.forEach(premises => {
            if (premises.street && premises.city) {
                this.completedPremisesIds.add(premises.id);
            }
        });
        
        // Format premises data for the table - only show premises with address
        this.premisesData = rawData
            .filter(premises => premises.street && premises.city)
            .map((premises, index) => ({
                id: index + 1, // Sequential ID for table display
                street: premises.street || '',
                city: premises.city || '',
                state: premises.state || '',
                country: premises.country || '',
                postalCode: premises.postalCode || ''
            }));
    }

    validateAllSections() {
        const vehicleComponent = this.template.querySelector('c-ri_-vehicle-details');
        const driverComponent = this.template.querySelector('c-ri_-driver-details');
        const premisesComponent = this.template.querySelector('c-ri_-premises-details');

        let isValid = true;
        let errorMessage = '';

        // Validate vehicles
        if (vehicleComponent) {
            const vehicleValid = vehicleComponent.validateVehicleData();
            if (!vehicleValid) {
                isValid = false;
                errorMessage += 'Vehicle validation failed. ';
            }
        }

        // Validate drivers
        if (driverComponent) {
            const driverValid = driverComponent.validateDriverData();
            if (!driverValid) {
                isValid = false;
                errorMessage += 'Driver validation failed. ';
            }
        }

        // Validate premises
        if (premisesComponent) {
            const premisesValid = premisesComponent.validatePremisesData();
            if (!premisesValid) {
                isValid = false;
                errorMessage += 'Premises validation failed. ';
            }
        }

        // Check if at least one vehicle and one driver are provided
        if (vehicleComponent) {
            const vehicleData = vehicleComponent.getVehicleDataWithoutValidation();
            if (!vehicleData || vehicleData.length === 0) {
                isValid = false;
                errorMessage += 'At least one vehicle is required. ';
            }
        } else {
            isValid = false;
            errorMessage += 'At least one vehicle is required. ';
        }

        if (driverComponent) {
            const driverData = driverComponent.getDriverDataWithoutValidation();
            if (!driverData || driverData.length === 0) {
                isValid = false;
                errorMessage += 'At least one driver is required. ';
            }
        } else {
            isValid = false;
            errorMessage += 'At least one driver is required. ';
        }

        if (!isValid) {
            this.showToast('Validation Error', errorMessage.trim(), 'error');
        }

        return isValid;
    }

    getAllData() {
        const vehicleComponent = this.template.querySelector('c-ri_-vehicle-details');
        const driverComponent = this.template.querySelector('c-ri_-driver-details');
        const premisesComponent = this.template.querySelector('c-ri_-premises-details');

        const data = {
            vehicles: vehicleComponent ? vehicleComponent.getVehicleData() : [],
            drivers: driverComponent ? driverComponent.getDriverData() : [],
            premises: premisesComponent ? premisesComponent.getPremisesData() : []
        };

        return data;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    // Public method to validate all sections
    @api validateAllData() {
        return this.validateAllSections();
    }

    // Public method to get all data
    @api getAllSchedulesData() {
        if (!this.validateAllSections()) {
            return null;
        }
        return this.getAllData();
    }
}
