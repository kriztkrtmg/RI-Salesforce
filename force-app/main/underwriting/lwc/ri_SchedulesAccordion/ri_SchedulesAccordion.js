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
        { label: 'Mileage', fieldName: 'mileage', type: 'number' },
        {
            type: 'action',
            typeAttributes: {
                rowActions: [
                    { label: 'Edit', name: 'edit_vehicle' },
                    { label: 'Delete', name: 'delete_vehicle' }
                ]
            }
        }
    ];

    // Driver table columns
    driverColumns = [
        { label: 'First Name', fieldName: 'firstName', type: 'text' },
        { label: 'Last Name', fieldName: 'lastName', type: 'text' },
        { label: 'Gender', fieldName: 'gender', type: 'text' },
        { label: 'Date of Birth', fieldName: 'dateOfBirth', type: 'date' },
        { label: 'Marital Status', fieldName: 'maritalStatus', type: 'text' },
        { label: 'License Number', fieldName: 'driversLicenseNumber', type: 'text' },
        { label: 'License State', fieldName: 'stateLicensed', type: 'text' },
        {
            type: 'action',
            typeAttributes: {
                rowActions: [
                    { label: 'Edit', name: 'edit_driver' },
                    { label: 'Delete', name: 'delete_driver' }
                ]
            }
        }
    ];

    // Premises table columns
    premisesColumns = [
        { label: 'Street', fieldName: 'street', type: 'text' },
        { label: 'City', fieldName: 'city', type: 'text' },
        { label: 'State', fieldName: 'state', type: 'text' },
        { label: 'Country', fieldName: 'country', type: 'text' },
        { label: 'Postal Code', fieldName: 'postalCode', type: 'text' },
        {
            type: 'action',
            typeAttributes: {
                rowActions: [
                    { label: 'Edit', name: 'edit_premises' },
                    { label: 'Delete', name: 'delete_premises' }
                ]
            }
        }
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
        
        // Format vehicle data for the table - only show vehicles that are explicitly saved (in completedVehicleIds)
        this.vehicleData = rawData
            .filter(vehicle => this.completedVehicleIds.has(vehicle.id))
            .map((vehicle, index) => ({
                id: index + 1, // Sequential ID for table display
                originalId: vehicle.id, // Original vehicle ID for editing/deleting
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
        
        // Format driver data for the table - only show drivers that are explicitly saved (in completedDriverIds)
        this.driverData = rawData
            .filter(driver => this.completedDriverIds.has(driver.id))
            .map((driver, index) => ({
                id: index + 1, // Sequential ID for table display
                originalId: driver.id, // Original driver ID for editing/deleting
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
        
        // Format premises data for the table - only show premises that are explicitly saved (in completedPremisesIds)
        this.premisesData = rawData
            .filter(premises => this.completedPremisesIds.has(premises.id))
            .map((premises, index) => ({
                id: index + 1, // Sequential ID for table display
                originalId: premises.id, // Original premises ID for editing/deleting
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
                errorMessage += 'Please complete all vehicle details or remove incomplete vehicles. ';
            }
        }

        // Validate drivers
        if (driverComponent) {
            const driverValid = driverComponent.validateDriverData();
            if (!driverValid) {
                isValid = false;
                errorMessage += 'Please complete all driver details or remove incomplete drivers. ';
            }
        }

        // Validate premises
        if (premisesComponent) {
            const premisesValid = premisesComponent.validatePremisesData();
            if (!premisesValid) {
                isValid = false;
                errorMessage += 'Please complete all premises details or remove incomplete premises. ';
            }
        }

        // Check if at least one vehicle and one driver are provided
        if (vehicleComponent) {
            const vehicleData = vehicleComponent.getVehicleDataWithoutValidation();
            if (!vehicleData || vehicleData.length === 0) {
                isValid = false;
                errorMessage += 'Cannot proceed without at least 1 vehicle detail. ';
            }
        } else {
            isValid = false;
            errorMessage += 'Cannot proceed without at least 1 vehicle detail. ';
        }

        if (driverComponent) {
            const driverData = driverComponent.getDriverDataWithoutValidation();
            if (!driverData || driverData.length === 0) {
                isValid = false;
                errorMessage += 'Cannot proceed without at least 1 driver detail. ';
            }
        } else {
            isValid = false;
            errorMessage += 'Cannot proceed without at least 1 driver detail. ';
        }

        if (!isValid) {
            this.showToast('Error', errorMessage.trim(), 'error');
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

    // Handle table row actions
    handleRowAction(event) {
        const actionName = event.detail.action.name;
        const row = event.detail.row;
        
        switch (actionName) {
            case 'edit_vehicle':
                this.editVehicle(row);
                break;
            case 'delete_vehicle':
                this.deleteVehicle(row);
                break;
            case 'edit_driver':
                this.editDriver(row);
                break;
            case 'delete_driver':
                this.deleteDriver(row);
                break;
            case 'edit_premises':
                this.editPremises(row);
                break;
            case 'delete_premises':
                this.deletePremises(row);
                break;
        }
    }

    deleteVehicle(row) {
        if (confirm('Are you sure you want to delete this vehicle?')) {
            const vehicleComponent = this.template.querySelector('c-ri_-vehicle-details');
            if (vehicleComponent) {
                vehicleComponent.deleteVehicleById(row.originalId);
            }
        }
    }

    deleteDriver(row) {
        if (confirm('Are you sure you want to delete this driver?')) {
            const driverComponent = this.template.querySelector('c-ri_-driver-details');
            if (driverComponent) {
                driverComponent.deleteDriverById(row.originalId);
            }
        }
    }

    deletePremises(row) {
        if (confirm('Are you sure you want to delete this premises?')) {
            const premisesComponent = this.template.querySelector('c-ri_-premises-details');
            if (premisesComponent) {
                premisesComponent.deletePremisesById(row.originalId);
            }
        }
    }

    editVehicle(row) {
        const vehicleComponent = this.template.querySelector('c-ri_-vehicle-details');
        if (vehicleComponent) {
            vehicleComponent.editVehicle(row.originalId);
        }
    }

    editDriver(row) {
        const driverComponent = this.template.querySelector('c-ri_-driver-details');
        if (driverComponent) {
            driverComponent.editDriver(row.originalId);
        }
    }

    editPremises(row) {
        const premisesComponent = this.template.querySelector('c-ri_-premises-details');
        if (premisesComponent) {
            premisesComponent.editPremises(row.originalId);
        }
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
