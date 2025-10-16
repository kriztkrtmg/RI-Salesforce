import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getStateCodes from '@salesforce/apex/RI_QuotingPicklistController.getStateCodes';
import getPicklistLabels from '@salesforce/apex/RI_Utils.getPicklistLabels';

export default class Ri_DriverDetails extends LightningElement {
    @api recordId;
    @api completedDriverIds = new Set();
    @track drivers = [];
    @track isLoading = false;

    driverCounter = 0;

    // Picklist options
    @track genderOptions = [];
    @track maritalStatusOptions = [];
    @track stateOptions = [];

    connectedCallback() {
        this.addDriver();
        this.loadAllPicklistValues();
    }

    async loadAllPicklistValues() {
        try {
            this.isLoading = true;
            
            // Load all picklist values in parallel
            const [stateCodes, picklistLabels] = await Promise.all([
                getStateCodes(),
                getPicklistLabels({ fieldApiNames: ['Gender__c', 'Marital_Status__c'], sObjectName: 'Driver__c' })
            ]);

            // Set state options
            this.stateOptions = stateCodes;

            // Set gender options
            const genderMap = picklistLabels.Gender__c || {};
            this.genderOptions = Object.entries(genderMap).map(([value, label]) => ({
                label,
                value
            }));

            // Set marital status options
            const maritalStatusMap = picklistLabels.Marital_Status__c || {};
            this.maritalStatusOptions = Object.entries(maritalStatusMap).map(([value, label]) => ({
                label,
                value
            }));

        } catch (error) {
            this.showErrorToast('Error loading picklist values: ' + error.body.message);
            console.error('Error loading picklist values:', error);
        } finally {
            this.isLoading = false;
        }
    }

    addDriver() {
        this.driverCounter++;
        const newDriver = {
            dateOfBirth: '',
            dateOfBirthVariant: '',
            displayNumber: this.drivers.length + 1,
            driversLicenseNumber: '',
            driversLicenseNumberVariant: '',
            errors: {},
            firstName: '',
            firstNameVariant: '',
            gender: '',
            genderVariant: '',
            id: this.driverCounter,
            lastName: '',
            lastNameVariant: '',
            maritalStatus: '',
            maritalStatusVariant: '',
            middleName: '',
            middleNameVariant: '',
            stateLicensed: '',
            stateLicensedVariant: ''
        };
        this.drivers = [...this.drivers, newDriver];
        this.dispatchDriverDataChange();
    }

    removeDriver(event) {
        const driverId = parseInt(event.target.dataset.id);
        this.drivers = this.drivers.filter(driver => driver.id !== driverId);
        // Renumber drivers after removal
        this.renumberDrivers();
    }

    renumberDrivers() {
        this.drivers = this.drivers.map((driver, index) => {
            const updatedDriver = { ...driver };
            updatedDriver.displayNumber = index + 1;
            return updatedDriver;
        });
        // Force reactivity by creating a new array
        this.drivers = [...this.drivers];
        this.dispatchDriverDataChange();
    }

    handleDriverChange(event) {
        const driverId = parseInt(event.target.dataset.id);
        const field = event.target.name;
        const value = event.target.value;

        this.drivers = this.drivers.map(driver => {
            if (driver.id === driverId) {
                const updatedDriver = { ...driver, [field]: value };
                
                // Clear error for this field when user provides a valid value
                if (updatedDriver.errors && updatedDriver.errors[field] && value && value.toString().trim() !== '') {
                    updatedDriver.errors[field] = '';
                    // Also clear the variant
                    const variantField = field + 'Variant';
                    if (updatedDriver[variantField] !== undefined) {
                        updatedDriver[variantField] = '';
                    }
                }
                
                return updatedDriver;
            }
            return driver;
        });
        
        // Force reactivity by creating a new array
        this.drivers = [...this.drivers];
        this.dispatchDriverDataChange();
    }

    validateDrivers() {
        let isValid = true;
        // Only validate incomplete drivers (those not in the completed set)
        const driversToValidate = this.drivers.filter(driver => !this.isDriverCompleted(driver.id));
        const updatedDrivers = this.drivers.map(driver => {
            const errors = {};
            
            // Only validate incomplete drivers
            if (!this.isDriverCompleted(driver.id)) {
                if (!driver.firstName) {
                    errors.firstName = 'First Name is required';
                    isValid = false;
                }
                if (!driver.lastName) {
                    errors.lastName = 'Last Name is required';
                    isValid = false;
                }
                if (!driver.gender) {
                    errors.gender = 'Gender is required';
                    isValid = false;
                }
                if (!driver.dateOfBirth) {
                    errors.dateOfBirth = 'Date of Birth is required';
                    isValid = false;
                } else {
                    // Validate age (must be at least 16)
                    const birthDate = new Date(driver.dateOfBirth);
                    const today = new Date();
                    const age = today.getFullYear() - birthDate.getFullYear();
                    const monthDiff = today.getMonth() - birthDate.getMonth();
                    if (monthDiff < 0 || (monthDiff === 0 && today.getDate() < birthDate.getDate())) {
                        age--;
                    }
                    if (age < 16) {
                        errors.dateOfBirth = 'Driver must be at least 16 years old';
                        isValid = false;
                    }
                }
                if (!driver.maritalStatus) {
                    errors.maritalStatus = 'Marital Status is required';
                    isValid = false;
                }
                if (!driver.driversLicenseNumber) {
                    errors.driversLicenseNumber = 'Driver\'s License Number is required';
                    isValid = false;
                }
                if (!driver.stateLicensed) {
                    errors.stateLicensed = 'State Licensed is required';
                    isValid = false;
                }
            }
            
            return { ...driver, errors };
        });
        
        this.drivers = updatedDrivers;
        return isValid;
    }

    get hasDrivers() {
        return this.drivers.length > 0;
    }

    get driverCount() {
        return this.drivers.length;
    }

    // Helper method to check if a driver is completed
    isDriverCompleted(driverId) {
        return this.completedDriverIds && this.completedDriverIds.has(driverId);
    }

    // Getter to return only incomplete drivers for display
    get incompleteDrivers() {
        return this.drivers.filter(driver => !this.isDriverCompleted(driver.id));
    }

    // Getter to return drivers that should be displayed in forms
    get driversToDisplay() {
        return this.drivers.filter(driver => !this.isDriverCompleted(driver.id));
    }

    get addDriverButtonLabel() {
        return this.drivers.length > 0 ? 'Add Another Driver' : 'Add Driver';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ message, title, variant }));
    }

    showErrorToast(message) {
        this.showToast('Error', message, 'error');
    }

    // Public method to get driver data for parent component
    @api getDriverData() {
        if (!this.validateDrivers()) {
            this.showToast('Validation Error', 'Please fix all validation errors before proceeding', 'error');
            return null;
        }
        return this.drivers;
    }

    // Public method to get driver data without validation (for counting)
    @api getDriverDataWithoutValidation() {
        return this.drivers;
    }

    // Public method to validate drivers
    @api validateDriverData() {
        return this.validateDrivers();
    }

    // Public method to delete a driver by ID
    @api deleteDriverById(driverId) {
        this.drivers = this.drivers.filter(driver => driver.id !== driverId);
        this.completedDriverIds.delete(driverId);
        this.renumberDrivers();
        this.dispatchDriverDataChange();
    }

    dispatchDriverDataChange() {
        const event = new CustomEvent('driverdatachange', {
            detail: this.drivers,
            bubbles: true
        });
        this.dispatchEvent(event);
    }

    // Save individual driver
    saveDriver(event) {
        const driverId = parseInt(event.target.dataset.id);
        const driver = this.drivers.find(d => d.id === driverId);
        
        if (!driver) {
            this.showErrorToast('Driver not found');
            return;
        }

        // Validate the specific driver
        const errors = {};
        let isValid = true;

        console.log('Starting validation for driver:', driver);

        if (!driver.firstName) {
            errors.firstName = 'First Name is required';
            isValid = false;
            console.log('First name validation failed');
        }
        if (!driver.lastName) {
            errors.lastName = 'Last Name is required';
            isValid = false;
        }
        if (!driver.gender) {
            errors.gender = 'Gender is required';
            isValid = false;
        }
        if (!driver.dateOfBirth) {
            errors.dateOfBirth = 'Date of Birth is required';
            isValid = false;
        } else {
            // Validate age (must be at least 16)
            const birthDate = new Date(driver.dateOfBirth);
            const today = new Date();
            const age = today.getFullYear() - birthDate.getFullYear();
            const monthDiff = today.getMonth() - birthDate.getMonth();
            if (monthDiff < 0 || (monthDiff === 0 && today.getDate() < birthDate.getDate())) {
                age--;
            }
            if (age < 16) {
                errors.dateOfBirth = 'Driver must be at least 16 years old';
                isValid = false;
            }
        }
        if (!driver.maritalStatus) {
            errors.maritalStatus = 'Marital Status is required';
            isValid = false;
        }
        if (!driver.driversLicenseNumber) {
            errors.driversLicenseNumber = 'Driver\'s License Number is required';
            isValid = false;
        }
        if (!driver.stateLicensed) {
            errors.stateLicensed = 'State Licensed is required';
            isValid = false;
        }

        // Update driver with errors and variants
        this.drivers = this.drivers.map(d => {
            if (d.id === driverId) {
                const updatedDriver = { ...d };
                // Set errors object
                updatedDriver.errors = { ...errors };
                // Set variant properties for each field
                updatedDriver.firstNameVariant = errors.firstName ? 'error' : '';
                updatedDriver.lastNameVariant = errors.lastName ? 'error' : '';
                updatedDriver.genderVariant = errors.gender ? 'error' : '';
                updatedDriver.dateOfBirthVariant = errors.dateOfBirth ? 'error' : '';
                updatedDriver.maritalStatusVariant = errors.maritalStatus ? 'error' : '';
                updatedDriver.driversLicenseNumberVariant = errors.driversLicenseNumber ? 'error' : '';
                updatedDriver.stateLicensedVariant = errors.stateLicensed ? 'error' : '';
                return updatedDriver;
            }
            return d;
        });
        this.drivers = [...this.drivers];

        if (!isValid) {
            return;
        }

        // Mark driver as completed and dispatch event
        this.completedDriverIds.add(driverId);
        this.dispatchDriverDataChange();
        this.showToast('Success', 'Driver saved successfully', 'success');
    }

    /**
     * @description Edit a driver by ID - loads the driver data into the form for editing
     * @param {number} driverId The ID of the driver to edit
     */
    @api
    editDriver(driverId) {
        const driver = this.drivers.find(d => d.id === driverId);
        if (driver) {
            // Remove from completed set so it shows in the form
            this.completedDriverIds.delete(driverId);
            
            // Clear any existing errors
            driver.errors = {};
            Object.keys(driver).forEach(key => {
                if (key.endsWith('Variant')) {
                    driver[key] = '';
                }
            });
            
            // Force reactivity
            this.drivers = [...this.drivers];
            this.dispatchDriverDataChange();
            
            this.showToast('Info', 'Driver loaded for editing', 'info');
        }
    }

}
