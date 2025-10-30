import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Ri_SchedulesAccordion extends LightningElement {
    @api recordId;
    @track activeSections = ['vehicles', 'drivers', 'premises'];
    @track submitError = '';
    _submitErrorTimer;
    @track vehicleData = [];
    @track driverData = [];
    @track premisesData = [];
    @track completedVehicleIds = new Set();
    @track completedDriverIds = new Set();
    @track completedPremisesIds = new Set();

    // Vehicle table columns
    vehicleColumns = [
        { fieldName: 'year', label: 'Year', type: 'text' },
        { fieldName: 'make', label: 'Make', type: 'text' },
        { fieldName: 'model', label: 'Model', type: 'text' },
        { fieldName: 'body', label: 'Body', type: 'text' },
        { fieldName: 'vin', label: 'VIN', type: 'text' },
        { fieldName: 'costNew', label: 'Cost New', type: 'currency', typeAttributes: { currencyCode: 'USD' } },
        { fieldName: 'mileage', label: 'Mileage', type: 'number' },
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
        { fieldName: 'firstName', label: 'First Name', type: 'text' },
        { fieldName: 'lastName', label: 'Last Name', type: 'text' },
        { fieldName: 'gender', label: 'Gender', type: 'text' },
        { fieldName: 'dateOfBirth', label: 'Date of Birth', type: 'date' },
        { fieldName: 'maritalStatus', label: 'Marital Status', type: 'text' },
        { fieldName: 'driversLicenseNumber', label: 'License Number', type: 'text' },
        { fieldName: 'stateLicensed', label: 'License State', type: 'text' },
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
        { fieldName: 'street', label: 'Street', type: 'text' },
        { fieldName: 'city', label: 'City', type: 'text' },
        { fieldName: 'state', label: 'State', type: 'text' },
        { fieldName: 'country', label: 'Country', type: 'text' },
        { fieldName: 'postalCode', label: 'Postal Code', type: 'text' },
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
                body: vehicle.body || '',
                costNew: vehicle.costNew || 0,
                id: index + 1, // Sequential ID for table display
                make: vehicle.make || '',
                mileage: vehicle.mileage || 0,
                model: vehicle.model || '',
                originalId: vehicle.id, // Original vehicle ID for editing/deleting
                vin: vehicle.vin || '',
                year: vehicle.year || ''
            }));
    }

    handleDriverDataChange(event) {
        const rawData = event.detail || [];
        
        // Format driver data for the table - only show drivers that are explicitly saved (in completedDriverIds)
        this.driverData = rawData
            .filter(driver => this.completedDriverIds.has(driver.id))
            .map((driver, index) => ({
                dateOfBirth: driver.dateOfBirth || '',
                driversLicenseNumber: driver.driversLicenseNumber || '',
                firstName: driver.firstName || '',
                gender: driver.gender || '',
                id: index + 1, // Sequential ID for table display
                lastName: driver.lastName || '',
                maritalStatus: driver.maritalStatus || '',
                originalId: driver.id, // Original driver ID for editing/deleting
                stateLicensed: driver.stateLicensed || ''
            }));
    }

    handlePremisesDataChange(event) {
        const rawData = event.detail || [];
        
        // Format premises data for the table - only show premises that are explicitly saved (in completedPremisesIds)
        this.premisesData = rawData
            .filter(premises => this.completedPremisesIds.has(premises.id))
            .map((premises, index) => ({
                city: premises.city || '',
                country: premises.country || '',
                id: index + 1, // Sequential ID for table display
                originalId: premises.id, // Original premises ID for editing/deleting
                postalCode: premises.postalCode || '',
                state: premises.state || '',
                street: premises.street || ''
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
            this.submitError = errorMessage.trim();
            this.showToast('Error', this.submitError, 'error');
            // ensure JIT visibility inside drawer
            requestAnimationFrame(() => {
                const el = this.template.querySelector('.submission-error');
                if (el && typeof el.scrollIntoView === 'function') {
                    el.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                }
            });
            // Auto-clear after ~2.5 seconds
            if (this._submitErrorTimer) {
                clearTimeout(this._submitErrorTimer);
            }
            this._submitErrorTimer = setTimeout(() => {
                this.submitError = '';
                this._submitErrorTimer = null;
            }, 7000);
        } else {
            this.submitError = '';
        }

        return isValid;
    }

    getAllData() {
        const vehicleComponent = this.template.querySelector('c-ri_-vehicle-details');
        const driverComponent = this.template.querySelector('c-ri_-driver-details');
        const premisesComponent = this.template.querySelector('c-ri_-premises-details');

        const data = {
            drivers: driverComponent ? driverComponent.getDriverData() : [],
            premises: premisesComponent ? premisesComponent.getPremisesData() : [],
            vehicles: vehicleComponent ? vehicleComponent.getVehicleData() : []
        };

        return data;
    }

    showToast(title, message, variant) {
        // Avoid platform toast to prevent duplicate with inline banner; bubble message only
        this.dispatchEvent(new CustomEvent('uwvalidationerror', {
            detail: { message },
            bubbles: true,
            composed: true
        }));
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
        this.dispatchEvent(new CustomEvent('uwvalidationerror', {
            detail: { message },
            bubbles: true,
            composed: true
        }));
    }
}
