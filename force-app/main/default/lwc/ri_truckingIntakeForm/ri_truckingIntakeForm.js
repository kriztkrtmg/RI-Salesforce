import { LightningElement, api, track } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRelatedRecords from '@salesforce/apex/RI_TruckingIntakeService.getRelatedRecords';
import updateAccount from '@salesforce/apex/RI_TruckingIntakeService.updateAccountAndAddRelated';
import { getRecordNotifyChange } from 'lightning/uiRecordApi';
export default class RiTruckingIntakeForm extends LightningElement {
    @track vehicles = [];
    @track drivers = [];
    @track vehicleFormFields = {};
    @track driverFormFields = {};
    @track addNewPolicy = false;
    nextVehicleId = 1;
    nextDriverId = 1;
    @track isLoading = false;

    _recordId;
    @api
    get recordId() {
        return this._recordId;
    }
    set recordId(value) {
        this._recordId = value;
        if (value) {
            this.loadRelatedRecords();
        }
    }

    loadRelatedRecords() {
        getRelatedRecords({ accountId: this.recordId })
            .then(result => {
                // Add existing vehicles with temporary IDs
                const existingVehicles = result.vehicles.map(vehicle => {
                    return {
                        ...vehicle,
                        id: `vehicle-${this.nextVehicleId++}`,
                        Body_Type__c: vehicle.Body_Type__c,
                        Year__c: vehicle.Year__c,
                        Make__c: vehicle.Make__c,
                        Model__c: vehicle.Model__c,
                        VIN__c: vehicle.VIN__c,
                        Value__c: vehicle.Value__c
                    };
                });
                this.vehicles = [...existingVehicles];

                // Add existing drivers with temporary IDs
                const existingDrivers = result.drivers.map(driver => {
                    return {
                        ...driver,
                        id: `driver-${this.nextDriverId++}`,
                        First_Name__c: driver.First_Name__c,
                        Last_Name__c: driver.Last_Name__c,
                        Date_of_Birth__c: driver.Date_of_Birth__c,
                        Date_of_Hire__c: driver.Date_of_Hire__c,
                        Driver_License__c: driver.Driver_License__c,
                        State__c: driver.State__c,
                        Years_Experience__c: driver.Years_Experience__c
                    };
                });
                this.drivers = [...existingDrivers];
            })
            .catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error loading related records',
                        message: error.body.message,
                        variant: 'error'
                    })
                );
            });
    }

    handleVehicleSubmit(event) {
        event.preventDefault();
        const fields = event.detail.fields;
        
        // Check if at least one field has a value
        const hasValues = Object.values(fields).some(value => value !== null && value !== '');
        
        if (!hasValues) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Vehicle Details Missing',
                    message: 'Please fill in at least one field for the vehicle',
                    variant: 'error'
                })
            );
            return;
        }

        // Validate Body Type: must have a value and be one of the allowed values
        const allowedBodyTypes = ['Tractor', 'Trailer', 'Truck', 'Box Truck', 'Other'];
        if (!fields.Body_Type__c ||
            !allowedBodyTypes.some(type => type.toLowerCase() === fields.Body_Type__c.toLowerCase())
        ) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Missing or Invalid Body Type',
                    message: 'Body Type must be one of: Tractor, Trailer, Truck, Box Truck, or Other',
                    variant: 'error'
                })
            );
            return;
        }
        
        // Create a new vehicle object with a unique ID
        const vehicle = {
            id: `vehicle-${this.nextVehicleId++}`,
            ...fields
        };
        
        // Add to vehicles array
        this.vehicles = [...this.vehicles, vehicle];
        
        // Reset all fields in the Vehicles form
        const vehicleForm = this.template.querySelector('lightning-record-edit-form[data-id="vehicleForm"]');
        if (vehicleForm) {
            const inputFields = vehicleForm.querySelectorAll('lightning-input-field');
            inputFields.forEach(field => {
                field.reset();
            });
        }
    }

    handleDriverSubmit(event) {
        event.preventDefault();
        const fields = event.detail.fields;
        
        // Check if at least one field has a value
        const hasValues = Object.values(fields).some(value => value !== null && value !== '');
        
        if (!hasValues) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Driver Details Missing',
                    message: 'Please fill in at least one field for the driver',
                    variant: 'error'
                })
            );
            return;
        }
        
        // Create a new driver object with a unique ID
        const driver = {
            id: `driver-${this.nextDriverId++}`,
            ...fields
        };
        
        // Add to drivers array
        this.drivers = [...this.drivers, driver];
        
        // Reset all fields in the Drivers tab
        const driverForm = this.template.querySelector('lightning-record-edit-form[data-id="driverForm"]');
        if (driverForm) {
            const inputFields = driverForm.querySelectorAll('lightning-input-field');
            inputFields.forEach(field => {
                field.reset();
            });
        }
    }

    removeVehicle(event) {
        const vehicleId = event.target.dataset.id;
        this.vehicles = this.vehicles.filter(vehicle => vehicle.id !== vehicleId);
    }

    removeDriver(event) {
        const driverId = event.target.dataset.id;
        this.drivers = this.drivers.filter(driver => driver.id !== driverId);
    }

    handleSubmit(event) {
        event.preventDefault();
        this.isLoading = true;
        const fields = event.detail.fields;
        // Prepare the request object for Apex
        const request = {
            accountId: this.recordId,
            updatedFields: fields,
            newVehicles: this.vehicles
                .filter(vehicle => !vehicle.Id)
                .map(vehicle => {
                    const { ...vehicleWithoutId } = vehicle;
                    delete vehicleWithoutId.id;
                    return vehicleWithoutId;
                }),
            newDrivers: this.drivers
                .filter(driver => !driver.Id)
                .map(driver => {
                    const { ...driverWithoutId } = driver;
                    delete driverWithoutId.id;
                    return driverWithoutId;
                }),
            addNewPolicy: this.addNewPolicy
        };
        updateAccount(request)
            .then(result => {
                let msg = `Saved! Vehicles added: ${result.vehiclesAdded}, Drivers added: ${result.driversAdded}`;
                if (this.addNewPolicy) {
                    msg += ', Policy added!';
                }
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: msg,
                        variant: 'success'
                    })
                );
                this.dispatchEvent(new CloseActionScreenEvent());
                this.loadRelatedRecords(); // Refresh the lists
                this.isLoading = false;
                getRecordNotifyChange([{recordId: this.recordId}]);
            })
            .catch(error => {
                let message = 'Unknown error';
                // Check for DML field errors
                if (error.body && error.body.output && error.body.output.fieldErrors) {
                    // Collect all field error messages
                    message = Object.values(error.body.output.fieldErrors)
                        .map(fieldErrArr => fieldErrArr.map(e => e.message).join(', '))
                        .join(', ');
                } else if (error.body && error.body.message) {
                    message = error.body.message;
                } else if (error.message) {
                    message = error.message;
                }
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error saving details',
                        message,
                        variant: 'error'
                    })
                );
                this.isLoading = false;
            });
    }

    handleToggleChange(event) {
        this.addNewPolicy = event.target.checked;
    }
}