import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getVRNABaseURL from '@salesforce/apex/RI_VehicleAPIService.getVRNABaseURL';

const VIN_LENGTH = 17;
const DEFAULT_DELAY = 200;
const NUMERIC_FIELD_DELAY = 1500;
const INCREMENT_BY_ONE = 1;
const MIN_NUMERIC_VALUE = 1;

export default class Ri_VehicleDetails extends LightningElement {
    @api recordId;
    @api completedVehicleIds = new Set();
    @track vehicles = [];
    @track vehicleYears = [];
    @track vehicleMakes = [];
    @track vehicleModels = [];
    @track vehicleBodies = [];
    @track isLoading = false;
    @track baseUrl = '';

    vehicleCounter = 0;
    
    // Vehicle entry method options
    vehicleEntryMethodOptions = [
        { label: 'Year/Make/Model', value: 'yearMakeModel' },
        { label: 'VIN', value: 'vin' }
    ];

    async connectedCallback() {
        await this.loadBaseURL();
        this.addVehicle();
        this.loadVehicleYears();
    }

    async loadBaseURL() {
        try {
            this.baseUrl = await getVRNABaseURL();
        } catch (error) {
            console.error('Error loading base URL:', error);
            // Fallback to QA URL if service fails
            this.baseUrl = 'https://qa.api.vrna.renegadeinsurance.com';
        }
    }

    async loadVehicleYears() {
        
        try {
            this.isLoading = true;
            
            const response = await fetch(`${this.baseUrl}/precis/impl/api/v1/vehicles/years`, {
                method: 'GET',
                headers: {
                    'Content-Type': 'application/json'
                }
            });
            
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            
            const data = await response.json();
            
            if (data.status === 200 && data.data) {
                this.vehicleYears = data.data.map(item => ({
                    label: item.name,
                    value: item.code
                }));
            } else {
                throw new Error('Invalid response format from VRNA API');
            }
        } catch (error) {
            console.error('Error loading vehicle years:', error);
            this.showErrorToast('Error loading vehicle years: ' + error.message);
        } finally {
            this.isLoading = false;
        }
    }

    addVehicle() {
        this.vehicleCounter += INCREMENT_BY_ONE;
        const newVehicle = {
            body: '',
            bodyVariant: '',
            costNew: '',
            costNewVariant: '',
            displayNumber: this.vehicles.length + INCREMENT_BY_ONE,
            errors: {},
            id: this.vehicleCounter,
            make: '',
            makeVariant: '',
            mileage: '',
            mileageVariant: '',
            model: '',
            modelVariant: '',
            showVinField: false,
            showYearMakeModelFields: false,
            vehicleEntryMethod: '',
            vehicleEntryMethodVariant: '',
            vin: '',
            vinVariant: '',
            year: '',
            yearVariant: ''
        };
        this.vehicles = [...this.vehicles, newVehicle];
        this.dispatchVehicleDataChange();
    }

    removeVehicle(event) {
        const vehicleId = parseInt(event.target.dataset.id);
        this.vehicles = this.vehicles.filter(vehicle => vehicle.id !== vehicleId);
        // Renumber vehicles after removal
        this.renumberVehicles();
        this.dispatchVehicleDataChange();
    }

    renumberVehicles() {
        this.vehicles = this.vehicles.map((vehicle, index) => {
            const updatedVehicle = { ...vehicle };
            updatedVehicle.displayNumber = index + 1;
            return updatedVehicle;
        });
        // Force reactivity by creating a new array
        this.vehicles = [...this.vehicles];
    }

    async handleVehicleChange(event) {
        const vehicleId = parseInt(event.target.dataset.id);
        const field = event.target.name;
        const value = event.target.type === 'checkbox' ? event.target.checked : event.target.value;

        this.vehicles = this.vehicles.map(vehicle => {
            if (vehicle.id === vehicleId) {
                // Prevent values less than 1 for numeric fields
                let processedValue = value;
                if ((field === 'costNew' || field === 'mileage') && value && parseFloat(value) < MIN_NUMERIC_VALUE) {
                    processedValue = MIN_NUMERIC_VALUE.toString();
                }
                
                const updatedVehicle = { ...vehicle, [field]: processedValue };
                
                // Clear error for this field when user provides a valid value
                if (updatedVehicle.errors && updatedVehicle.errors[field] && processedValue && processedValue.toString().trim() !== '') {
                    // Only clear if the field is now valid based on its type
                    let shouldClear = false;
                    if (field === 'vehicleEntryMethod' && value) {
                        shouldClear = true;
                    } else if (field === 'year' && value) {
                        shouldClear = true;
                    } else if (field === 'make' && value) {
                        shouldClear = true;
                    } else if (field === 'model' && value) {
                        shouldClear = true;
                    } else if (field === 'body' && value) {
                        shouldClear = true;
                    } else if (field === 'vin' && value && value.length === VIN_LENGTH) {
                        shouldClear = true;
                    } else if (field === 'costNew' && processedValue && parseFloat(processedValue) >= MIN_NUMERIC_VALUE) {
                        shouldClear = true;
                    } else if (field === 'mileage' && processedValue && parseFloat(processedValue) >= MIN_NUMERIC_VALUE) {
                        shouldClear = true;
                    }
                    
                    if (shouldClear) {
                        updatedVehicle.errors[field] = '';
                        // Also clear the variant
                        const variantField = field + 'Variant';
                        if (updatedVehicle[variantField] !== undefined) {
                            updatedVehicle[variantField] = '';
                        }
                    }
                }
                
                // Handle vehicle entry method selection
                if (field === 'vehicleEntryMethod') {
                    if (value === 'yearMakeModel') {
                        updatedVehicle.showYearMakeModelFields = true;
                        updatedVehicle.showVinField = false;
                        // Clear VIN field when switching to Year/Make/Model
                        updatedVehicle.vin = '';
                    } else if (value === 'vin') {
                        updatedVehicle.showYearMakeModelFields = false;
                        updatedVehicle.showVinField = true;
                        // Clear Year/Make/Model/Body fields when switching to VIN
                        updatedVehicle.year = '';
                        updatedVehicle.make = '';
                        updatedVehicle.model = '';
                        updatedVehicle.body = '';
                    }
                }
                
                // Clear dependent fields when parent field changes
                if (field === 'year') {
                    updatedVehicle.make = '';
                    updatedVehicle.model = '';
                    updatedVehicle.body = '';
                    // Load makes for the selected year using VRNA API
                    this.loadVehicleMakes(value);
                } else if (field === 'make') {
                    updatedVehicle.model = '';
                    updatedVehicle.body = '';
                    // Load models for the selected year and make using VRNA API
                    this.loadVehicleModels(updatedVehicle.year, value);
                } else if (field === 'model') {
                    updatedVehicle.body = '';
                    // Load body types for the selected year, make, and model using VRNA API
                    this.loadVehicleBodyTypes(updatedVehicle.year, updatedVehicle.make, value);
                } else if (field === 'mileage') {
                    // Auto-check Work/School distance based on mileage
                    this.updateWorkSchoolDistance(updatedVehicle, value);
                }
                
                return updatedVehicle;
            }
            return vehicle;
        });
        
        // Force reactivity by creating a new array
        this.vehicles = [...this.vehicles];
        this.dispatchVehicleDataChange(field);
    }

    async loadVehicleMakes(year) {
        
        if (!year) {
            console.warn('Year is required for loading makes');
            return;
        }

        try {
            this.isLoading = true;
            
            const response = await fetch(`${this.baseUrl}/precis/impl/api/v1/vehicles/makes?year=${encodeURIComponent(year)}`, {
                method: 'GET',
                headers: {
                    'Content-Type': 'application/json'
                }
            });
            
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            
            const data = await response.json();
            
            if (data.status === 200 && data.data) {
                this.vehicleMakes = data.data.map(item => ({
                    label: item.name,
                    value: item.code
                }));
            } else {
                throw new Error('Invalid response format from VRNA API');
            }
        } catch (error) {
            console.error('Error loading vehicle makes:', error);
            this.showErrorToast('Error loading vehicle makes: ' + error.message);
        } finally {
            this.isLoading = false;
        }
    }

    async loadVehicleModels(year, make) {
        
        if (!year || !make) {
            console.warn('Year and make are required for loading models');
            return;
        }

        try {
            this.isLoading = true;
            
            const response = await fetch(`${this.baseUrl}/precis/impl/api/v1/vehicles/models?year=${encodeURIComponent(year)}&make=${encodeURIComponent(make)}`, {
                method: 'GET',
                headers: {
                    'Content-Type': 'application/json'
                }
            });
            
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            
            const data = await response.json();
            
            if (data.status === 200 && data.data) {
                this.vehicleModels = data.data.map(item => ({
                    label: item.name,
                    value: item.code
                }));
            } else {
                throw new Error('Invalid response format from VRNA API');
            }
        } catch (error) {
            console.error('Error loading vehicle models:', error);
            this.showErrorToast('Error loading vehicle models: ' + error.message);
        } finally {
            this.isLoading = false;
        }
    }

    async loadVehicleBodyTypes(year, make, model) {
        
        if (!year || !make || !model) {
            console.warn('Year, make, and model are required for loading body types');
            return;
        }

        try {
            this.isLoading = true;
            
            const response = await fetch(`${this.baseUrl}/precis/impl/api/v1/vehicles/attributes?year=${encodeURIComponent(year)}&make=${encodeURIComponent(make)}&model=${encodeURIComponent(model)}`, {
                method: 'GET',
                headers: {
                    'Content-Type': 'application/json'
                }
            });
            
            if (!response.ok) {
                throw new Error(`HTTP error! status: ${response.status}`);
            }
            
            const data = await response.json();
            
            if (data.status === 200 && data.data) {
                this.vehicleBodies = data.data.map(item => ({
                    label: item.name,  // Use the full name like "HATCHBACK 4 Front 1.5L Gas"
                    value: item.name   // Use name as value too since it contains the full description
                }));
            } else {
                throw new Error('Invalid response format from VRNA API');
            }
        } catch (error) {
            console.error('Error loading vehicle body types:', error);
            this.showErrorToast('Error loading vehicle body types: ' + error.message);
        } finally {
            this.isLoading = false;
        }
    }

    updateWorkSchoolDistance(vehicle, mileage) {
        
        // Reset both checkboxes first
        vehicle.workSchoolLessThan15 = false;
        vehicle.workSchool15Plus = false;
        
        // Parse mileage as number
        const mileageNum = parseFloat(mileage);
        
        if (!isNaN(mileageNum) && mileageNum > 0) {
            if (mileageNum < 15) {
                vehicle.workSchoolLessThan15 = true;
            } else if (mileageNum >= 15) {
                vehicle.workSchool15Plus = true;
            }
        } else {
            console.error('Invalid mileage value, no checkboxes selected');
        }
    }

    validateVehicles() {
        let isValid = true;
        const updatedVehicles = this.vehicles.map(vehicle => {
            const errors = {};
            
            // Only validate incomplete vehicles
            if (!this.isVehicleCompleted(vehicle.id)) {
                // Validate vehicle entry method
                if (!vehicle.vehicleEntryMethod) {
                    errors.vehicleEntryMethod = 'Please select how you want to add the vehicle';
                    isValid = false;
                }
                
                // Validate based on entry method
                if (vehicle.vehicleEntryMethod === 'yearMakeModel') {
                    if (!vehicle.year) {
                        errors.year = 'Year is required';
                        isValid = false;
                    }
                    if (!vehicle.make) {
                        errors.make = 'Make is required';
                        isValid = false;
                    }
                    if (!vehicle.model) {
                        errors.model = 'Model is required';
                        isValid = false;
                    }
                    if (!vehicle.body) {
                        errors.body = 'Body is required';
                        isValid = false;
                    }
                } else if (vehicle.vehicleEntryMethod === 'vin') {
                    if (!vehicle.vin) {
                        errors.vin = 'VIN is required';
                        isValid = false;
                    } else if (vehicle.vin.length !== VIN_LENGTH) {
                        errors.vin = 'VIN must be 17 characters';
                        isValid = false;
                    }
                }
                
                // Always validate these fields
                if (!vehicle.costNew) {
                    errors.costNew = 'Cost New is required';
                    isValid = false;
                } else if (parseFloat(vehicle.costNew) < MIN_NUMERIC_VALUE) {
                    errors.costNew = 'Cost New must be greater than 0';
                    isValid = false;
                }
                if (!vehicle.mileage) {
                    errors.mileage = 'Mileage is required';
                    isValid = false;
                } else if (parseFloat(vehicle.mileage) < MIN_NUMERIC_VALUE) {
                    errors.mileage = 'Mileage must be greater than 0';
                    isValid = false;
                }
            }
            
            return { ...vehicle, errors };
        });
        
        this.vehicles = updatedVehicles;
        return isValid;
    }

    get hasVehicles() {
        return this.vehicles.length > 0;
    }

    get vehicleCount() {
        return this.vehicles.length;
    }

    get addVehicleButtonLabel() {
        return this.vehicles.length > 0 ? 'Add Another Vehicle' : 'Add Vehicle';
    }

    // Helper method to check if a vehicle is completed
    isVehicleCompleted(vehicleId) {
        return this.completedVehicleIds && this.completedVehicleIds.has(vehicleId);
    }

    // Getter to return only incomplete vehicles for display
    get incompleteVehicles() {
        return this.vehicles.filter(vehicle => !this.isVehicleCompleted(vehicle.id));
    }

    // Getter to return vehicles that should be displayed in forms
    get vehiclesToDisplay() {
        return this.vehicles.filter(vehicle => !this.isVehicleCompleted(vehicle.id));
    }


    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ message, title, variant }));
    }

    dispatchVehicleDataChange(fieldName = null) {
        // Clear any existing timeout
        if (this.dataChangeTimeout) {
            clearTimeout(this.dataChangeTimeout);
        }
        
        // Use longer delay for numeric fields that can cause premature table creation
        let delay = DEFAULT_DELAY; // Default delay
        if (fieldName === 'mileage' || fieldName === 'costNew') {
            delay = NUMERIC_FIELD_DELAY; // Longer delay for numeric fields
        }
        
        // Debounce the data change event to prevent table updates on every keystroke
        this.dataChangeTimeout = setTimeout(() => {
            const event = new CustomEvent('vehicledatachange', {
                bubbles: true,
                detail: this.vehicles
            });
            this.dispatchEvent(event);
        }, delay);
    }

    showErrorToast(message) {
        this.showToast('Error', message, 'error');
    }

    // Public method to get vehicle data for parent component
    @api getVehicleData() {
        if (!this.validateVehicles()) {
            this.showToast('Validation Error', 'Please fix all validation errors before proceeding', 'error');
            return null;
        }
        return this.vehicles;
    }

    // Public method to get vehicle data without validation (for counting)
    @api getVehicleDataWithoutValidation() {
        return this.vehicles;
    }

    // Public method to validate vehicles
    @api validateVehicleData() {
        return this.validateVehicles();
    }

    // Public method to delete a vehicle by ID
    @api deleteVehicleById(vehicleId) {
        this.vehicles = this.vehicles.filter(vehicle => vehicle.id !== vehicleId);
        this.completedVehicleIds.delete(vehicleId);
        this.renumberVehicles();
        this.dispatchVehicleDataChange();
    }

    // Save individual vehicle
    saveVehicle(event) {
        const vehicleId = parseInt(event.target.dataset.id);
        const vehicle = this.vehicles.find(v => v.id === vehicleId);
        
        if (!vehicle) {
            this.showErrorToast('Vehicle not found');
            return;
        }
        
        // Validate the specific vehicle
        const errors = {};
        let isValid = true;

        // Validate vehicle entry method
        if (!vehicle.vehicleEntryMethod) {
            errors.vehicleEntryMethod = 'Please select how you want to add the vehicle';
            isValid = false;
        }

        // Validate based on entry method
        if (vehicle.vehicleEntryMethod === 'yearMakeModel') {
            if (!vehicle.year) {
                errors.year = 'Year is required';
                isValid = false;
            }
            if (!vehicle.make) {
                errors.make = 'Make is required';
                isValid = false;
            }
            if (!vehicle.model) {
                errors.model = 'Model is required';
                isValid = false;
            }
            if (!vehicle.body) {
                errors.body = 'Body is required';
                isValid = false;
            }
            // VIN is optional for Year/Make/Model, but if provided, must be 17 characters
            if (vehicle.vin && vehicle.vin.length !== VIN_LENGTH) {
                errors.vin = 'VIN must be 17 characters if provided';
                isValid = false;
            }
        } else if (vehicle.vehicleEntryMethod === 'vin') {
            if (!vehicle.vin) {
                errors.vin = 'VIN is required';
                isValid = false;
            } else if (vehicle.vin.length !== VIN_LENGTH) {
                errors.vin = 'VIN must be 17 characters';
                isValid = false;
            }
        }

        // Always validate these fields
        if (!vehicle.costNew) {
            errors.costNew = 'Cost New is required';
            isValid = false;
        } else if (parseFloat(vehicle.costNew) < MIN_NUMERIC_VALUE) {
            errors.costNew = 'Cost New must be greater than 0';
            isValid = false;
        }
        if (!vehicle.mileage) {
            errors.mileage = 'Mileage is required';
            isValid = false;
        } else if (parseFloat(vehicle.mileage) < MIN_NUMERIC_VALUE) {
            errors.mileage = 'Mileage must be greater than 0';
            isValid = false;
        }

        // Update vehicle with errors and variants
        this.vehicles = this.vehicles.map(v => {
            if (v.id === vehicleId) {
                const updatedVehicle = { ...v };
                // Set errors object
                updatedVehicle.errors = { ...errors };
                // Set variant properties for each field
                updatedVehicle.vehicleEntryMethodVariant = errors.vehicleEntryMethod ? 'error' : '';
                updatedVehicle.yearVariant = errors.year ? 'error' : '';
                updatedVehicle.makeVariant = errors.make ? 'error' : '';
                updatedVehicle.modelVariant = errors.model ? 'error' : '';
                updatedVehicle.bodyVariant = errors.body ? 'error' : '';
                updatedVehicle.vinVariant = errors.vin ? 'error' : '';
                updatedVehicle.costNewVariant = errors.costNew ? 'error' : '';
                updatedVehicle.mileageVariant = errors.mileage ? 'error' : '';
                return updatedVehicle;
            }
            return v;
        });
        this.vehicles = [...this.vehicles];

        if (!isValid) { 
            return;
        }

        // Mark vehicle as completed and dispatch event
        this.completedVehicleIds.add(vehicleId);
        this.dispatchVehicleDataChange();
        this.showToast('Success', 'Vehicle saved successfully', 'success');
    }

    /**
     * @description Edit a vehicle by ID - loads the vehicle data into the form for editing
     * @param {number} vehicleId The ID of the vehicle to edit
     */
    @api
    editVehicle(vehicleId) {
        const vehicle = this.vehicles.find(v => v.id === vehicleId);
        if (vehicle) {
            // Remove from completed set so it shows in the form
            this.completedVehicleIds.delete(vehicleId);
            
            // Clear any existing errors
            vehicle.errors = {};
            Object.keys(vehicle).forEach(key => {
                if (key.endsWith('Variant')) {
                    vehicle[key] = '';
                }
            });
            
            // Force reactivity
            this.vehicles = [...this.vehicles];
            this.dispatchVehicleDataChange();
            
            this.showToast('Info', 'Vehicle loaded for editing', 'info');
        }
    }

}
