import getAppointmentStatus from '@salesforce/apex/RI_CarrierAttributeController.getAppointmentStatus';
import getCarrierAttributes from '@salesforce/apex/RI_CarrierAttributeController.getCarrierAttributes';
import getDiscountPicklistValues from '@salesforce/apex/RI_CarrierAttributeController.getDiscountPicklistValues';
import getLobPicklistValues from '@salesforce/apex/RI_CarrierAttributeController.getLobPicklistValues';
import getRaterAvailableOptions from '@salesforce/apex/RI_CarrierAttributeController.getRaterAvailableOptions';
import getStatePicklistValues from '@salesforce/apex/RI_CarrierAttributeController.getStatePicklistValues';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { LightningElement, track } from 'lwc';

export default class CarrierAttributeSearch extends LightningElement {
    @track carrierName = '';
    @track selectedState = 'All';
    @track selectedLob = 'All';
    @track selectedDiscounts = [];
    @track additionalQualifier = '';
    @track selectedAppointmentStatus = 'All';
    @track selectedRaterAvailable = 'All';

    @track stateOptions = [];
    @track lobOptions = [];
    @track discountOptions = [];
    @track appointmentStatuses = [];
    @track raterAvailableOptions = [];

    @track pagedData = [];
    @track currentPage = 1;
    @track totalPages = 0;
    @track disablePrevious = true;
    @track disableNext = true;

    @track data = [];
    @track columns = [
        { label: 'Carrier Name', fieldName: 'Carrier_Name__c' },
        { label: 'State', fieldName: 'State__c' },
        { label: 'Line of Business', fieldName: 'Appointed_LOBs__c' },
        { label: 'Renegade Appointment Status', fieldName: 'Renegade_Appointment__c' },
        { label: 'Discount', fieldName: 'Discounts__c' },
        { label: 'Additional Qualifier', fieldName: 'Additional_Qualifier__c' },
        { label: 'Rater Available?', fieldName: 'Rater_Available__c', type: 'boolean' },
        { label: 'Quoting Portal', fieldName: 'Carrier__r.Carrier_Portal_URL__c' }
    ];

    connectedCallback() {
        this.fetchPicklistValues();
        this.handleSearch();
    }

    fetchPicklistValues() {
        // Fetch picklist values for state, lob, and discount (these methods need to be defined in your Apex controller)
        getStatePicklistValues()
            .then(result => {
                this.stateOptions = result.map(state => ({ label: state, value: state }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });

        getLobPicklistValues()
            .then(result => {
                this.lobOptions = result.map(lob => ({ label: lob, value: lob }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });

        getDiscountPicklistValues()
            .then(result => {
                this.discountOptions = result.map(discount => ({ label: discount, value: discount }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });

        getAppointmentStatus()
            .then(result => {
                this.appointmentStatuses = result.map(appointmentStatus => ({ label: appointmentStatus, value: appointmentStatus }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });

        getRaterAvailableOptions()
            .then(result => {
            this.raterAvailableOptions = result.map(raterAvailable => ({ label: raterAvailable, value: raterAvailable }));
            })
            .catch(error => {
                this.showErrorToast(error);
            });
    }

    handleInputChange(event) {
        const field = event.target.dataset.id;
        if (field === 'carrier') {
            this.carrierName = event.target.value;
        } else if (field === 'discount') {
            this.selectedDiscounts = event.detail.value;
            alert("Discounts: "+this.selectedDiscounts);
        } else if (field === 'additionalQualifier') {
            this.additionalQualifier = event.target.value;
        }
        else if (field === 'appointmentStatus') {
            this.selectedAppointmentStatus = event.target.value;
        }
        else if (field === 'raterAvailable') {
            this.selectedRaterAvailable = event.target.value;
        }
        else if (field === 'state') {
            this.selectedState = event.target.value;
        }
        else if (field === 'lob') {
            this.selectedLob = event.target.value;
        }
        this.handleSearch();
    }

    handleMultiSelectChange(event) {
        const field = event.target.dataset.id;
    }

    handleSearch() {

        getCarrierAttributes({
            state: this.selectedState,
            lob: this.selectedLob,
            discounts: this.selectedDiscounts,
            appointmentStatus: this.selectedAppointmentStatus,
            additionalQualifier: this.additionalQualifier,
            raterAvailable: this.selectedRaterAvailable
        })
            .then(result => {
                this.data = result;
            })
            .catch(error => {
                this.showErrorToast(error);
            });
    }

    updatePagedData() {
        const start = (this.currentPage - 1) * PAGE_SIZE;
        const end = start + PAGE_SIZE;
        this.pagedData = this.data.slice(start, end);
        this.disablePrevious = this.currentPage === 1;
        this.disableNext = this.currentPage === this.totalPages;
    }

    handlePrevious() {
        if (this.currentPage > 1) {
            this.currentPage -= 1;
            this.updatePagedData();
        }
    }

    handleNext() {
        if (this.currentPage < this.totalPages) {
            this.currentPage += 1;
            this.updatePagedData();
        }
    }

    showErrorToast(error) {
        const evt = new ShowToastEvent({
            title: "Error",
            message: error.body.message,
            variant: "error"
        });
        this.dispatchEvent(evt);
    }
}
